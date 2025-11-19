-- 04_rollback.sql
-- Rollback function to restore a selected version from data_versions back to the main table
-- Usage: SELECT public.rollback_to_version('items', <row_id>, <version>);

CREATE OR REPLACE FUNCTION public.rollback_to_version(p_table TEXT, p_rowid BIGINT, p_version INTEGER)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_hist RECORD;
    v_table_ident regclass;
    v_sql TEXT;
BEGIN
    SELECT * INTO v_hist FROM public.data_versions
    WHERE table_name = p_table AND row_id = p_rowid AND version = p_version
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN format('no history entry found for %s id=%s v=%s', p_table, p_rowid, p_version);
    END IF;

    -- Ensure table exists
    BEGIN
        v_table_ident := p_table::regclass;
    EXCEPTION WHEN OTHERS THEN
        RETURN format('table "%s" does not exist', p_table);
    END;

    -- If the historical entry represents a delete (data_new IS NULL), re-insert the old row
    IF v_hist.data_new IS NULL AND v_hist.data_old IS NOT NULL THEN
        -- Try to delete any existing row with same id (avoid PK conflict) then re-insert snapshot
        EXECUTE format('DELETE FROM %I WHERE id = $1', p_table) USING p_rowid;
        v_sql := format('INSERT INTO %I SELECT * FROM json_populate_record(NULL::%I, $1::json)', p_table, p_table);
        EXECUTE v_sql USING v_hist.data_old::text;
        RETURN format('restored (re-inserted) %s id=%s version=%s', p_table, p_rowid, p_version);
    END IF;

    -- If snapshot exists (data_old or data_new), replace current row with chosen snapshot.
    IF v_hist.data_old IS NOT NULL THEN
        -- delete current row if exists, then insert the historical record
        EXECUTE format('DELETE FROM %I WHERE id = $1', p_table) USING p_rowid;
        v_sql := format('INSERT INTO %I SELECT * FROM json_populate_record(NULL::%I, $1::json)', p_table, p_table);
        EXECUTE v_sql USING v_hist.data_old::text;
        RETURN format('rolled back (replaced) %s id=%s version=%s', p_table, p_rowid, p_version);
    END IF;

    RETURN 'no-op';
END;
$$;