-- Innovative practices (item 6 of docs/reviews/2026-12-18_videos_and_description.md):
-- intercropping, crops under palms, rotation, companion plants, soilless culture.
-- Qualitative guidance only, each row tied to a source. Rows start as drafts
-- and farmers see them only after the owner publishes them.

create table innovative_practices (
  id text primary key,
  kind text not null check (kind in ('intercropping', 'oasis_layers', 'rotation', 'companion', 'hydroponics')),
  title_ar text not null check (length(title_ar) <= 200),
  title_en text not null check (length(title_en) <= 200),
  summary_ar text not null check (length(summary_ar) <= 1000),
  summary_en text not null check (length(summary_en) <= 1000),
  benefits_ar text check (length(benefits_ar) <= 2000),
  benefits_en text check (length(benefits_en) <= 2000),
  cautions_ar text check (length(cautions_ar) <= 2000),
  cautions_en text check (length(cautions_en) <= 2000),
  crop_ids text check (length(crop_ids) <= 500),
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint innovative_practices_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);

alter table innovative_practices enable row level security;
create policy innovative_practices_read on innovative_practices for select to anon, authenticated
  using (status = 'published');
create policy innovative_practices_admin_all on innovative_practices for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
