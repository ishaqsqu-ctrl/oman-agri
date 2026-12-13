-- Closed pest and disease library (PLAN 3.1, SPEC §8-9). The image diagnosis is
-- restricted to these rows, so it cannot invent a pest name. Chemical control is
-- deliberately absent: the dose comes from the registered label only (CLAUDE.md rule 3).
-- referral: 'engineer' = needs an engineer or a lab to confirm; 'ministry' = report to
-- the Ministry (quarantine pest or national programme). Rule 6: any referral, or a
-- diagnosis under 70 % confidence, goes to an engineer before any pesticide is shown.
create table pests (
  id text primary key,
  name_ar text not null,
  name_en text not null,
  scientific_name text,
  kind text not null check (kind in
    ('insect', 'mite', 'fungus', 'oomycete', 'bacterium', 'phytoplasma', 'virus', 'nematode')),
  referral text check (referral in ('engineer', 'ministry')),
  referral_reason_ar text,
  referral_reason_en text,
  symptoms_ar text,
  symptoms_en text,
  prevention_ar text,
  prevention_en text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint pests_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null)),
  constraint pests_referral_reason check (referral is null or referral_reason_ar is not null)
);

-- Which crop a pest attacks, the part attacked and (when a source gives it for Oman)
-- the months the pest is active, for the seasonal calendar.
create table crop_pests (
  crop_id text not null references crops(id) on delete cascade,
  pest_id text not null references pests(id) on delete cascade,
  parts_ar text,
  parts_en text,
  active_months smallint[] check (active_months <@ array[1,2,3,4,5,6,7,8,9,10,11,12]::smallint[]),
  months_note_ar text,
  months_note_en text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  primary key (crop_id, pest_id),
  constraint crop_pests_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
create index crop_pests_pest_idx on crop_pests (pest_id);

alter table pests enable row level security;
alter table crop_pests enable row level security;
create policy pests_read on pests for select to anon, authenticated using (status = 'published');
create policy pests_admin_all on pests for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
create policy crop_pests_read on crop_pests for select to anon, authenticated using (status = 'published');
create policy crop_pests_admin_all on crop_pests for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
