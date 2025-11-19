-- 01_schema.sql
-- Main table + history table creation

-- Example main table: items
CREATE TABLE IF NOT EXISTS public.items (
    id BIGSERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    price NUMERIC(12,2),
    metadata JSONB,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- History table storing versions for any tracked table
CREATE TABLE IF NOT EXISTS public.data_versions (
    history_id BIGSERIAL PRIMARY KEY,
    table_name TEXT NOT NULL,
    row_id BIGINT NOT NULL,
    operation TEXT NOT NULL, -- 'INSERT','UPDATE','DELETE'
    version INTEGER NOT NULL,
    data_old JSONB, -- nullable for inserts
    data_new JSONB, -- nullable for deletes
    changed_by TEXT, -- optional: application user
    changed_at TIMESTAMPTZ DEFAULT now()
);

-- Index for fast lookup
CREATE INDEX IF NOT EXISTS idx_data_versions_table_row ON public.data_versions(table_name, row_id, version DESC);
