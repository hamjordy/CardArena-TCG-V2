-- Applied to the CardArena-TCG-V2 Supabase project as migration create_psa_slabs.
-- PSA graded cards are stored separately from raw collection_cards and binder_cards.
create table if not exists public.psa_slabs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  cert_number text,
  grade numeric(3,1) not null check (grade >= 1 and grade <= 10),
  game text not null,
  card_name text not null,
  set_name text,
  card_number text,
  language text,
  year_label text,
  front_image_url text,
  slab_image_url text,
  estimated_value_eur numeric(12,2),
  price_source text,
  price_observed_at timestamptz,
  recognition_data jsonb not null default '{}'::jsonb,
  collection_card_id uuid references public.collection_cards(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists psa_slabs_user_created_idx on public.psa_slabs (user_id, created_at desc);
create index if not exists psa_slabs_user_game_idx on public.psa_slabs (user_id, game);
create index if not exists psa_slabs_collection_card_idx on public.psa_slabs (collection_card_id) where collection_card_id is not null;
create unique index if not exists psa_slabs_user_cert_unique
  on public.psa_slabs (user_id, lower(cert_number))
  where cert_number is not null and length(trim(cert_number)) > 0;

alter table public.psa_slabs enable row level security;

create policy "Users can view their own PSA slabs"
  on public.psa_slabs for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users can insert their own PSA slabs"
  on public.psa_slabs for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Users can update their own PSA slabs"
  on public.psa_slabs for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Users can delete their own PSA slabs"
  on public.psa_slabs for delete to authenticated using ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.psa_slabs to authenticated;

-- Private storage for PSA label/slab photos.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('psa-slab-photos', 'psa-slab-photos', false, 8388608, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = false, file_size_limit = 8388608,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'];

-- Storage policies are scoped to the first folder segment (the authenticated user UUID).
create policy "Users can view own PSA slab photos"
  on storage.objects for select to authenticated
  using (bucket_id = 'psa-slab-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "Users can upload own PSA slab photos"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'psa-slab-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "Users can update own PSA slab photos"
  on storage.objects for update to authenticated
  using (bucket_id = 'psa-slab-photos' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'psa-slab-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "Users can delete own PSA slab photos"
  on storage.objects for delete to authenticated
  using (bucket_id = 'psa-slab-photos' and (storage.foldername(name))[1] = auth.uid()::text);
