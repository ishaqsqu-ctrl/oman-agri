-- Signed-in farmers save plots through the REST API; the plots trigger computes
-- the area with extensions.st_area (20261130000006_farms.sql). That needs USAGE
-- on the extensions schema for the API roles. Supabase usually grants it by
-- default; this states it explicitly so the app never depends on that default.
grant usage on schema extensions to anon, authenticated;
