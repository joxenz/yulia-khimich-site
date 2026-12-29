drop policy if exists "Public reads published projects" on public.site_projects;
create policy "Public reads published projects" on public.site_projects
for select to anon, authenticated using (published = true or lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Public reads published materials" on public.site_materials;
create policy "Public reads published materials" on public.site_materials
for select to anon, authenticated using (published = true or lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');

-- Reduce repeated JWT evaluation and avoid overlapping permissive SELECT policies.
-- Admin SELECT access is already included in the public-read policies' admin predicate.

drop policy if exists "Admin manages projects" on public.site_projects;
drop policy if exists "Admin inserts projects" on public.site_projects;
create policy "Admin inserts projects" on public.site_projects
for insert to authenticated with check (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin updates projects" on public.site_projects;
create policy "Admin updates projects" on public.site_projects
for update to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin deletes projects" on public.site_projects;
create policy "Admin deletes projects" on public.site_projects
for delete to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin manages materials" on public.site_materials;
drop policy if exists "Admin inserts materials" on public.site_materials;
create policy "Admin inserts materials" on public.site_materials
for insert to authenticated with check (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin updates materials" on public.site_materials;
create policy "Admin updates materials" on public.site_materials
for update to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin deletes materials" on public.site_materials;
create policy "Admin deletes materials" on public.site_materials
for delete to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin manages site content" on public.site_content;
drop policy if exists "Admin inserts site content" on public.site_content;
create policy "Admin inserts site content" on public.site_content
for insert to authenticated with check (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin updates site content" on public.site_content;
create policy "Admin updates site content" on public.site_content
for update to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin deletes site content" on public.site_content;
create policy "Admin deletes site content" on public.site_content
for delete to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin reads leads" on public.site_leads;
create policy "Admin reads leads" on public.site_leads
for select to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin updates leads" on public.site_leads;
create policy "Admin updates leads" on public.site_leads
for update to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin reads page views" on public.site_page_views;
create policy "Admin reads page views" on public.site_page_views
for select to authenticated using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin uploads site media" on storage.objects;
create policy "Admin uploads site media" on storage.objects
for insert to authenticated
with check (bucket_id = 'site-media' and lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin updates site media" on storage.objects;
create policy "Admin updates site media" on storage.objects
for update to authenticated
using (bucket_id = 'site-media' and lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com')
with check (bucket_id = 'site-media' and lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin deletes site media" on storage.objects;
create policy "Admin deletes site media" on storage.objects
for delete to authenticated
using (bucket_id = 'site-media' and lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
