-- Trusted server code, such as the function that will create staff accounts,
-- uses the service role. Projects without Supabase's automatic grants need
-- this stated.
grant usage on schema public to service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;
