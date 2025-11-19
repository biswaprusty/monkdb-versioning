-- 02_triggers.sql
-- Triggers for versioning (INSERT / UPDATE / DELETE)

CREATE OR REPLACE FUNCTION public.f_data_versioning() RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_table TEXT := TG_TABLE_NAME;
    v_rowid BIGINT;
    v_old JSONB;
    v_new JSONB;
    v_op TEXT := TG_OP; -- 'INSERT','UPDATE','DELETE'
    v_ver INTEGER;
BEGIN
    IF v_op = 'INSERT' THEN
        v_rowid := NEW.id;
        v_old := NULL;
        v_new := to_jsonb(NEW);
    ELSIF v_op = 'UPDATE' THEN
        v_rowid := NEW.id;
        v_old := to_jsonb(OLD);
        v_new := to_jsonb(NEW);
    ELSIF v_op = 'DELETE' THEN
        v_rowid := OLD.id;
        v_old := to_jsonb(OLD);
        v_new := NULL;
    END IF;

    -- compute next version for this row
    SELECT COALESCE(MAX(version), 0) + 1 INTO v_ver
    FROM public.data_versions
    WHERE table_name = v_table
      AND row_id = v_rowid;

    INSERT INTO public.data_versions(
        table_name, row_id, operation, version, data_old, data_new, changed_by, changed_at
    ) VALUES (
        v_table, v_rowid, v_op, v_ver, v_old, v_new, current_user, now()
    );

    IF v_op = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$;

-- Attach triggers to tracked table(s)
DROP TRIGGER IF EXISTS trg_items_versioning ON public.items;
CREATE TRIGGER trg_items_versioning
    BEFORE INSERT OR UPDATE OR DELETE ON public.items
    FOR EACH ROW EXECUTE FUNCTION public.f_data_versioning();
