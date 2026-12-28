-- YULIA KHIMICH tour CMS
-- Apply once in Supabase SQL Editor. Review existing policies before re-running.
create table if not exists public.tours (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 title text not null,
 slug text not null unique,
 description text default '',
 scenes jsonb not null default '[]'::jsonb,
 published boolean not null default false,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.tours enable row level security;
drop policy if exists "Public can read published tours" on public.tours;
create policy "Public can read published tours" on public.tours for select
using (published = true or (auth.uid() = owner_id and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com'));
drop policy if exists "Admin can insert own tours" on public.tours;
create policy "Admin can insert own tours" on public.tours for insert to authenticated
with check (auth.uid() = owner_id and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin can update own tours" on public.tours;
create policy "Admin can update own tours" on public.tours for update to authenticated
using (auth.uid() = owner_id and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com')
with check (auth.uid() = owner_id and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');
drop policy if exists "Admin can delete own tours" on public.tours;
create policy "Admin can delete own tours" on public.tours for delete to authenticated
using (auth.uid() = owner_id and lower(coalesce(auth.jwt()->>'email','')) = 'egorovkirill846@gmail.com');
create index if not exists tours_published_created_idx on public.tours (published, created_at desc);

insert into storage.buckets (id,name,public) values ('tour-panoramas','tour-panoramas',true)
on conflict (id) do update set public=true;
drop policy if exists "Public can view tour panoramas" on storage.objects;
create policy "Public can view tour panoramas" on storage.objects for select
using (bucket_id='tour-panoramas');
drop policy if exists "Admin can upload tour panoramas" on storage.objects;
create policy "Admin can upload tour panoramas" on storage.objects for insert to authenticated
with check (bucket_id='tour-panoramas' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com');
drop policy if exists "Admin can update tour panoramas" on storage.objects;
create policy "Admin can update tour panoramas" on storage.objects for update to authenticated
using (bucket_id='tour-panoramas' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com')
with check (bucket_id='tour-panoramas' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com');
drop policy if exists "Admin can delete tour panoramas" on storage.objects;
create policy "Admin can delete tour panoramas" on storage.objects for delete to authenticated
using (bucket_id='tour-panoramas' and lower(coalesce(auth.jwt()->>'email',''))='egorovkirill846@gmail.com');

create or replace function public.set_tours_updated_at() returns trigger language plpgsql as $$
begin new.updated_at=now(); return new; end; $$;
drop trigger if exists set_tours_updated_at on public.tours;
create trigger set_tours_updated_at before update on public.tours
for each row execute function public.set_tours_updated_at();
