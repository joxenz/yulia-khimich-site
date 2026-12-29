-- YULIA KHIMICH CMS extension.
-- Additive only: does not alter public.tours or the tour-panoramas bucket.
-- Apply only after explicit approval of the hosted database change.

create table if not exists public.site_projects (
  id uuid primary key default gen_random_uuid(),
  title_ru text not null default '' check (char_length(title_ru) <= 200),
  title_en text not null default '' check (char_length(title_en) <= 200),
  category_ru text not null default '' check (char_length(category_ru) <= 120),
  category_en text not null default '' check (char_length(category_en) <= 120),
  description_ru text not null default '' check (char_length(description_ru) <= 12000),
  description_en text not null default '' check (char_length(description_en) <= 12000),
  image_url text not null default '' check (char_length(image_url) <= 2048),
  location text not null default '' check (char_length(location) <= 200),
  project_year text not null default '' check (char_length(project_year) <= 12),
  sort_order integer not null default 0,
  published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint site_projects_title_present check (length(trim(title_ru)) > 0 or length(trim(title_en)) > 0)
);

create table if not exists public.site_materials (
  id uuid primary key default gen_random_uuid(),
  title_ru text not null default '' check (char_length(title_ru) <= 200),
  title_en text not null default '' check (char_length(title_en) <= 200),
  image_url text not null default '' check (char_length(image_url) <= 2048),
  sort_order integer not null default 0,
  published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint site_materials_title_present check (length(trim(title_ru)) > 0 or length(trim(title_en)) > 0)
);

create table if not exists public.site_content (
  content_key text primary key check (content_key ~ '^[a-zA-Z][a-zA-Z0-9_]{0,79}$'),
  value_ru text not null default '' check (char_length(value_ru) <= 12000),
  value_en text not null default '' check (char_length(value_en) <= 12000),
  updated_at timestamptz not null default now()
);

create table if not exists public.site_leads (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 1 and 120),
  email text not null check (char_length(email) between 5 and 254 and email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),
  phone text not null default '' check (char_length(phone) <= 40),
  message text not null check (char_length(trim(message)) between 1 and 6000),
  status text not null default 'new' check (status in ('new','in_progress','done')),
  created_at timestamptz not null default now()
);

create table if not exists public.site_page_views (
  id bigint generated always as identity primary key,
  page_path text not null default '/' check (char_length(page_path) between 1 and 500),
  created_at timestamptz not null default now()
);

alter table public.site_projects enable row level security;
alter table public.site_materials enable row level security;
alter table public.site_content enable row level security;
alter table public.site_leads enable row level security;
alter table public.site_page_views enable row level security;

-- Public visitors can only read published portfolio content.
drop policy if exists "Public reads published projects" on public.site_projects;
create policy "Public reads published projects" on public.site_projects
for select to anon, authenticated
using (published = true or lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin manages projects" on public.site_projects;
create policy "Admin manages projects" on public.site_projects
for all to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com')
with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Public reads published materials" on public.site_materials;
create policy "Public reads published materials" on public.site_materials
for select to anon, authenticated
using (published = true or lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin manages materials" on public.site_materials;
create policy "Admin manages materials" on public.site_materials
for all to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com')
with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Public reads site content" on public.site_content;
create policy "Public reads site content" on public.site_content
for select to anon, authenticated using (true);

drop policy if exists "Admin manages site content" on public.site_content;
create policy "Admin manages site content" on public.site_content
for all to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com')
with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

-- Anonymous clients cannot insert leads directly. The public-intake Edge Function validates fields and rate-limits submissions.
drop policy if exists "Public can submit leads" on public.site_leads;

drop policy if exists "Admin reads leads" on public.site_leads;
create policy "Admin reads leads" on public.site_leads
for select to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin updates leads" on public.site_leads;
create policy "Admin updates leads" on public.site_leads
for update to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com')
with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

-- Anonymous clients cannot insert analytics rows directly. The public-intake Edge Function rate-limits writes.
drop policy if exists "Public records page views" on public.site_page_views;

drop policy if exists "Admin reads page views" on public.site_page_views;
create policy "Admin reads page views" on public.site_page_views
for select to authenticated
using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

-- Private rate-limit state. Only the server-side Edge Function may execute the RPC.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;

create table if not exists private.public_intake_rate_limits (
  ip_hash text not null,
  action text not null check (action in ('lead','view')),
  window_started_at timestamptz not null,
  request_count integer not null check (request_count >= 1),
  primary key (ip_hash, action)
);
alter table private.public_intake_rate_limits enable row level security;
revoke all on private.public_intake_rate_limits from public, anon, authenticated;
grant select, insert, update, delete on private.public_intake_rate_limits to service_role;

create or replace function public.consume_public_intake_limit(
  p_ip_hash text, p_action text, p_window_seconds integer, p_max_requests integer
)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare v_request_count integer;
begin
  if p_ip_hash is null or length(p_ip_hash) <> 64
     or p_action not in ('lead','view')
     or p_window_seconds < 1 or p_window_seconds > 86400
     or p_max_requests < 1 or p_max_requests > 1000 then
    return false;
  end if;

  insert into private.public_intake_rate_limits as current_limit
    (ip_hash, action, window_started_at, request_count)
  values (p_ip_hash, p_action, pg_catalog.now(), 1)
  on conflict (ip_hash, action) do update
    set window_started_at = case
          when current_limit.window_started_at + pg_catalog.make_interval(secs => p_window_seconds) <= pg_catalog.now()
          then pg_catalog.now() else current_limit.window_started_at end,
        request_count = case
          when current_limit.window_started_at + pg_catalog.make_interval(secs => p_window_seconds) <= pg_catalog.now()
          then 1 else current_limit.request_count + 1 end
    where current_limit.window_started_at + pg_catalog.make_interval(secs => p_window_seconds) <= pg_catalog.now()
       or current_limit.request_count < p_max_requests
  returning request_count into v_request_count;

  if (extract(epoch from now())::bigint % 3600) = 0 then
    delete from private.public_intake_rate_limits
    where window_started_at < pg_catalog.now() - interval '2 days';
  end if;
  return v_request_count is not null;
end;
$$;

revoke all on function public.consume_public_intake_limit(text, text, integer, integer) from public, anon, authenticated;
grant execute on function public.consume_public_intake_limit(text, text, integer, integer) to service_role;

-- A generic timestamp trigger for editable CMS records.
create or replace function public.site_cms_set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists site_projects_set_updated_at on public.site_projects;
create trigger site_projects_set_updated_at before update on public.site_projects
for each row execute function public.site_cms_set_updated_at();

drop trigger if exists site_materials_set_updated_at on public.site_materials;
create trigger site_materials_set_updated_at before update on public.site_materials
for each row execute function public.site_cms_set_updated_at();

drop trigger if exists site_content_set_updated_at on public.site_content;
create trigger site_content_set_updated_at before update on public.site_content
for each row execute function public.site_cms_set_updated_at();

create index if not exists site_projects_public_order_idx on public.site_projects(published, sort_order);
create index if not exists site_materials_public_order_idx on public.site_materials(published, sort_order);
create index if not exists site_leads_created_idx on public.site_leads(created_at desc);
create index if not exists site_page_views_created_idx on public.site_page_views(created_at desc);

-- Create the media bucket only if absent; do not overwrite an existing bucket's settings.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('site-media', 'site-media', true, 10485760, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "Public reads site media" on storage.objects;
create policy "Public reads site media" on storage.objects
for select to anon, authenticated using (bucket_id = 'site-media');

drop policy if exists "Admin uploads site media" on storage.objects;
create policy "Admin uploads site media" on storage.objects
for insert to authenticated
with check (bucket_id = 'site-media' and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin updates site media" on storage.objects;
create policy "Admin updates site media" on storage.objects
for update to authenticated
using (bucket_id = 'site-media' and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com')
with check (bucket_id = 'site-media' and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Admin deletes site media" on storage.objects;
create policy "Admin deletes site media" on storage.objects
for delete to authenticated
using (bucket_id = 'site-media' and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

-- Seed default copy without overwriting future edits.
insert into public.site_content(content_key, value_ru, value_en) values
('heroDesc','Создаём архитектурные концепции частных домов и вилл, где пространство, свет и материал формируют цельный образ жизни.','We create architectural concepts for private houses and villas, where space, light and material come together to shape a considered way of living.'),
('projectsIntro','Архитектурные концепции и пространственные исследования. Портфолио будет постепенно дополняться.','Architectural concepts and spatial explorations. The portfolio will grow over time.'),
('statementText','Не следовать форме ради формы, а находить точное решение для места, человека и его будущего опыта.','Not form for form’s sake, but the right response to a place, a person and their future experience.'),
('aboutP1','YULIA KHIMICH — авторская архитектурная практика, исследующая связь человека, пространства и окружающей среды.','YULIA KHIMICH is an independent architecture practice exploring the relationship between people, space and the environment.'),
('aboutP2','В основе подхода — ясная композиция, естественный свет, тактильные материалы и внимание к деталям. Каждый проект начинается с понимания места и образа жизни будущих обитателей.','The practice is guided by clear composition, natural light, tactile materials and attention to detail. Every project begins with an understanding of its place and the lives of the people who will inhabit it.'),
('contactEmail','hello@yuliakhimich.ru','hello@yuliakhimich.ru')
on conflict (content_key) do nothing;


-- Follow-up migration: optimized CMS RLS policies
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


-- Follow-up migration: explicit Data API grants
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


-- Project workflow and lead management (idempotent follow-up).
alter table public.site_projects add column if not exists work_status text not null default 'in_progress';
alter table public.site_projects drop constraint if exists site_projects_work_status_check;
alter table public.site_projects add constraint site_projects_work_status_check
  check (work_status in ('planned','in_progress','completed','archived'));
create index if not exists site_projects_work_status_idx on public.site_projects(work_status);

drop policy if exists "Admin deletes leads" on public.site_leads;
create policy "Admin deletes leads" on public.site_leads
for delete to authenticated
using (lower(coalesce((select auth.jwt())->>'email','')) = 'egorovkirill846@gmail.com');
grant delete on public.site_leads to authenticated;
