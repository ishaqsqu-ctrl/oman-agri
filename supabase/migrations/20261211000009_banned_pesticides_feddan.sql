-- Prohibited pesticides (Ministerial Decision 160/2023, List A). Owner decision
-- 11 Dec 2026: a pesticide on this list is never recommended; others may be,
-- with the dose and pre-harvest interval from the product label.
create table banned_pesticides (
  seq int primary key,
  common_name text not null,
  use_ar text,
  use_codes text,
  trade_examples text,
  cas_rn text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint banned_pesticides_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
create index banned_pesticides_name_idx on banned_pesticides (lower(common_name));

alter table banned_pesticides enable row level security;
create policy banned_pesticides_read on banned_pesticides for select to anon, authenticated
  using (status = 'published');
create policy banned_pesticides_admin_all on banned_pesticides for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

-- The Omani feddan: 4200 m² (Ministerial Decision 84/2020, definitions item 13;
-- NCSI Statistical Year Book footnote "Feddan = 0.42 hectares").
update app_settings
   set value = '4200',
       note = 'Omani feddan = 4200 m²: Ministerial Decision 84/2020 (land-use regulation, definitions item 13); NCSI Statistical Year Book: Feddan = 0.42 ha.'
 where key = 'feddan_m2';
