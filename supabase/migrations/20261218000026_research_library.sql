-- Further reading for the advisor's search_library tool (research merge
-- step 6). Each row is a reference the advisor may point a farmer to, never
-- a recommendation. Rows start as drafts until the owner checks the title,
-- link and note against the paper.

create table research_library (
  id text primary key,
  title text not null check (length(title) <= 500),
  authors text check (length(authors) <= 500),
  year int check (year between 1900 and 2100),
  journal text check (length(journal) <= 300),
  doi text check (doi like '10.%'),
  url text check (url like 'https://%'),
  topic_ar text check (length(topic_ar) <= 200),
  crop_ids text check (length(crop_ids) <= 500),
  country_ar text check (length(country_ar) <= 200),
  open_access text check (open_access in ('yes', 'no', 'partial')),
  note_ar text check (length(note_ar) <= 1000),
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint research_library_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);

alter table research_library enable row level security;
create policy research_library_read on research_library for select to anon, authenticated
  using (status = 'published');
create policy research_library_admin_all on research_library for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
