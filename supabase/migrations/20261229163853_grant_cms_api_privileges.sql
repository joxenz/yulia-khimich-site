-- Explicit Data API grants. RLS remains the row-level authorization boundary.
grant usage on schema public to anon, authenticated, service_role;

grant select on public.site_projects, public.site_materials, public.site_content to anon;
grant select, insert, update, delete on public.site_projects, public.site_materials, public.site_content to authenticated;

grant select, update on public.site_leads to authenticated;
grant select on public.site_page_views to authenticated;

-- Only the Edge Function's server-side secret key can write anonymous intake data.
grant insert on public.site_leads, public.site_page_views to service_role;
grant usage, select on sequence public.site_page_views_id_seq to service_role;

-- Keep the rate-limit RPC callable only by the server role.
grant execute on function public.consume_public_intake_limit(text, text, integer, integer) to service_role;
