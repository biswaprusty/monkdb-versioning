-- sql/05_rollback_safe.sql
-- Safe rollback to a chosen version (fixed loop/variable issues)

CREATE OR REPLACE FUNCTION public.rollback_to_version_safe(
    p_table TEXT,       -- table name (unquoted, schema assumed public)
    p_rowid BIGINT,     -- primary key value (assumes PK column is named 'id')
    p_version INTEGER   -- version in data_versions table
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_hist RECORD;
    v_json JSONB;
    v_table_reg regclass;
    v_cols TEXT[] := ARRAY[]::TEXT[];  -- columns to update
    v_col_list TEXT := '';
    v_col_list_csv TEXT := '';
    v_sql TEXT;
    v_exists BOOLEAN;
    v_col TEXT; -- loop variable for json keys
BEGIN
    -- 1) validate table exists (ensure safe regclass resolution)
    BEGIN
        v_table_reg := ('public.' || p_table)::regclass;
    EXCEPTION WHEN OTHERS THEN
        RETURN format('table "%s" not found in public schema', p_table);
    END;

    -- 2) fetch history entry
    SELECT * INTO v_hist
    FROM public.data_versions
    WHERE table_name = p_table
      AND row_id = p_rowid
      AND version = p_version
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN format('no history entry found for %s id=%s v=%s', p_table, p_rowid, p_version);
    END IF;

    -- 3) choose snapshot: prefer data_new (state after op), else data_old (state before op)
    IF v_hist.data_new IS NOT NULL THEN
        v_json := v_hist.data_new;
    ELSE
        v_json := v_hist.data_old;
    END IF;

    IF v_json IS NULL THEN
        RETURN format('history entry has no usable snapshot (both data_old and data_new are null) for %s id=%s v=%s', p_table, p_rowid, p_version);
    END IF;

    -- 4) check if row exists currently
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM %s WHERE id = $1)', v_table_reg) INTO v_exists USING p_rowid;

    -- 5) iterate json keys and collect only those columns present in the real table (exclude 'id')
    FOR v_col IN SELECT jsonb_object_keys(v_json) LOOP
        IF v_col <> 'id' AND EXISTS (
            SELECT 1 FROM information_schema.columns c
            WHERE c.table_schema = 'public' AND c.table_name = p_table AND c.column_name = v_col
        ) THEN
            v_cols := array_append(v_cols, v_col);
        END IF;
    END LOOP;

    -- 6) prepare quoted column list for SQL if we have columns
    IF array_length(v_cols,1) IS NOT NULL THEN
        v_col_list_csv := (SELECT string_agg(format('%I', c), ', ') FROM unnest(v_cols) AS c);
        v_col_list := array_to_string(v_cols, ', ');
    END IF;

    -- 7) perform update or insert
    IF v_exists THEN
        IF v_col_list_csv IS NOT NULL AND v_col_list_csv <> '' THEN
            -- Build SQL like:
            -- UPDATE public.<table> SET (col1, col2) = (SELECT col1, col2 FROM json_populate_record(NULL::public.<table>, $1::json)) WHERE id = $2;
            v_sql := format(
                'UPDATE %s SET (%s) = (SELECT %s FROM json_populate_record(NULL::%s, $1::json)) WHERE id = $2',
                v_table_reg::text,
                v_col_list_csv,
                v_col_list_csv,
                v_table_reg::text
            );

            EXECUTE v_sql USING v_json::text, p_rowid;
            RETURN format('updated %s id=%s to version=%s (updated columns: %s)', p_table, p_rowid, p_version, v_col_list);
        ELSE
            RETURN format('snapshot contains no updatable columns for table %s (only id or no matching keys). Row exists, nothing changed.', p_table);
        END IF;
    ELSE
        -- Row doesn't exist -> try to insert entire snapshot (assumes snapshot includes id and required columns)
        BEGIN
            v_sql := format('INSERT INTO %s SELECT * FROM json_populate_record(NULL::%s, $1::json)', v_table_reg::text, v_table_reg::text);
            EXECUTE v_sql USING v_json::text;
            RETURN format('inserted %s id=%s from snapshot version=%s', p_table, p_rowid, p_version);
        EXCEPTION WHEN others THEN
            RAISE NOTICE 'failed to insert; SQL: %', v_sql;
            RETURN format('failed to insert row for %s id=%s from snapshot (error: %). Consider checking snapshot completeness.', p_table, p_rowid, SQLERRM);
        END;
    END IF;
END;
$$;
