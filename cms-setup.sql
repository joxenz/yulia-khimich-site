-- YULIA KHIMICH CMS extension. Safe additive migration: keeps existing tours and tour-panoramas.
-- Run once in Supabase SQL Editor. Does not alter or delete existing tour data.

create table if not exists public.site_projects (
  id uuid primary key default gen_random_uuid(),
  title_ru text not null default '',
  title_en text not null default '',
  category_ru text not null default '',
  category_en text not null default '',
  description_ru text not null default '',
  description_en text not null default '',
  image_url text not null default '',
  location text not null default '',
  project_year text not null default '',
  sort_order integer not null default 0,
  published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.site_materials (
  id uuid primary key default gen_random_uuid(),
  title_ru text not null default '',
  title_en text not null default '',
  image_url text not null default '',
  sort_order integer not null default 0,
  published boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists public.site_content (
  content_key text primary key,
  value_ru text not null default '',
  value_en text not null default '',
  updated_at timestamptz not null default now()
);
create table if not exists public.site_leads (
  id uuid primary key default gen_random_uuid(),
  name text not null default '',
  email text not null default '',
  phone text not null default '',
  message text not null default '',
  status text not null default 'new' check (status in ('new','in_progress','done')),
  created_at timestamptz not null default now()
);
create table if not exists public.site_page_views (
  id bigint generated always as identity primary key,
  page_path text not null default '/',
  created_at timestamptz not null default now()
);

alter table public.site_projects enable row level security;
alter table public.site_materials enable row level security;
alter table public.site_content enable row level security;
alter table public.site_leads enable row level security;
alter table public.site_page_views enable row level security;

drop policy if exists "Public reads published projects" on public.site_projects;
create policy "Public reads published projects" on public.site_projects for select to anon, authenticated using (published = true or lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin manages projects" on public.site_projects;
create policy "Admin manages projects" on public.site_projects for all to authenticated using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Public reads published materials" on public.site_materials;
create policy "Public reads published materials" on public.site_materials for select to anon, authenticated using (published = true or lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin manages materials" on public.site_materials;
create policy "Admin manages materials" on public.site_materials for all to authenticated using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Public reads site content" on public.site_content;
create policy "Public reads site content" on public.site_content for select to anon, authenticated using (true);
drop policy if exists "Admin manages site content" on public.site_content;
create policy "Admin manages site content" on public.site_content for all to authenticated using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

drop policy if exists "Public can submit leads" on public.site_leads;
create policy "Public can submit leads" on public.site_leads for insert to anon, authenticated with check (length(trim(name)) > 0 and length(trim(email)) > 3);
drop policy if exists "Admin reads leads" on public.site_leads;
create policy "Admin reads leads" on public.site_leads for select to authenticated using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin updates leads" on public.site_leads;
create policy "Admin updates leads" on public.site_leads for update to authenticated using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com') with check (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Public records page views" on public.site_page_views;
create policy "Public records page views" on public.site_page_views for insert to anon, authenticated with check (length(page_path) < 500);
drop policy if exists "Admin reads page views" on public.site_page_views;
create policy "Admin reads page views" on public.site_page_views for select to authenticated using (lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('site-media','site-media',true,10485760,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public=true, file_size_limit=10485760, allowed_mime_types=array['image/jpeg','image/png','image/webp'];

drop policy if exists "Public reads site media" on storage.objects;
create policy "Public reads site media" on storage.objects for select using (bucket_id='site-media');
drop policy if exists "Admin uploads site media" on storage.objects;
create policy "Admin uploads site media" on storage.objects for insert to authenticated with check (bucket_id='site-media' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com');
drop policy if exists "Admin updates site media" on storage.objects;
create policy "Admin updates site media" on storage.objects for update to authenticated using (bucket_id='site-media' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com') with check (bucket_id='site-media' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com');
drop policy if exists "Admin deletes site media" on storage.objects;
create policy "Admin deletes site media" on storage.objects for delete to authenticated using (bucket_id='site-media' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com');

create index if not exists site_projects_public_order_idx on public.site_projects(published,sort_order);
create index if not exists site_materials_public_order_idx on public.site_materials(published,sort_order);
create index if not exists site_leads_created_idx on public.site_leads(created_at desc);
create index if not exists site_page_views_created_idx on public.site_page_views(created_at desc);

-- Seed editable copy from the current homepage. Existing records are never overwritten.
insert into public.site_content(content_key,value_ru,value_en) values
('heroDesc','Создаём архитектурные концепции частных домов и вилл, где пространство, свет и материал формируют цельный образ жизни.','We create architectural concepts for private houses and villas, where space, light and material come together to shape a considered way of living.'),
('projectsIntro','Архитектурные концепции и пространственные исследования. Портфолио будет постепенно дополняться.','Architectural concepts and spatial explorations. The portfolio will grow over time.'),
('statementText','Не следовать форме ради формы, а находить точное решение для места, человека и его будущего опыта.','Not form for form’s sake, but the right response to a place, a person and their future experience.'),
('aboutP1','YULIA KHIMICH — авторская архитектурная практика, исследующая связь человека, пространства и окружающей среды.','YULIA KHIMICH is an independent architecture practice exploring the relationship between people, space and the environment.'),
('aboutP2','В основе подхода — ясная композиция, естественный свет, тактильные материалы и внимание к деталям. Каждый проект начинается с понимания места и образа жизни будущих обитателей.','The practice is guided by clear composition, natural light, tactile materials and attention to detail. Every project begins with an understanding of its place and the lives of the people who will inhabit it.'),
('contactEmail','hello@yuliakhimich.ru','hello@yuliakhimich.ru')
on conflict (content_key) do nothing;
