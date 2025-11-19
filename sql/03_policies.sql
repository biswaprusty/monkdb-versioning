-- 03_policies.sql
-- Optional: RLS / permissions example for data_versions

-- Example GRANTs (adjust roles to your environment)
-- Grant read only to app_admin and app_user example roles if present.
-- GRANT SELECT ON public.data_versions TO app_admin;
-- GRANT INSERT ON public.data_versions TO app_admin;

-- If you want row-level security on items (example)
-- ALTER TABLE public.items ENABLE ROW LEVEL SECURITY;
-- CREATE POLICY item_select_all ON public.items FOR SELECT USING ( true );
