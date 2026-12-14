-- PLAN 3.4: human consultations and the engineer dashboard (SPEC §9, §10).
--
-- A farmer asks (text + up to 3 photos + the farm details the app already
-- knows). A verified engineer claims the case, answers in a thread, and for
-- diagnosis cases records what it really was. Those confirmations, with the
-- farmer's consent, are the Omani photo set the 3.2 accuracy gate needs.
--
-- Privacy: a farmer sees only their own cases; an engineer sees open cases
-- (to claim one) and the cases they claimed; the admin sees all. Every state
-- change goes through a SECURITY DEFINER function that checks who is calling,
-- so nobody can update a case directly.

-- The engineer role is stored as text in checks below (not the enum literal),
-- because a value added to an enum cannot be used in the same transaction.
alter type user_role add value if not exists 'engineer';

create type consultation_topic as enum ('diagnosis', 'irrigation', 'fertilizer', 'spray', 'other');
create type consultation_status as enum ('open', 'claimed', 'answered', 'closed');
create type diagnosis_outcome as enum (
  'confirmed_pest',      -- a pest or disease from the library
  'unlisted_pest',       -- a real pest/disease not in the library yet
  'nutrient',            -- nutrient deficiency or excess
  'water_salinity',      -- thirst, waterlogging or salt
  'other_cause',         -- heat, wind, herbicide, mechanical...
  'unsure'               -- needs a field visit
);

-- ---------------------------------------------------------------------------
-- Engineers: anyone signed in may apply; only the admin verifies.

create table engineer_profiles (
  id uuid primary key references profiles(id) on delete cascade,
  full_name text not null check (length(full_name) between 2 and 120),
  specialties text[] not null default '{}',
  governorate_id text,
  bio text check (length(bio) <= 1000),
  verified boolean not null default false,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create function public.is_engineer() returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    join public.engineer_profiles e on e.id = p.id
    where p.id = auth.uid() and p.role::text = 'engineer' and e.verified
  );
$$;

-- Only the admin changes verification; the engineer edits the rest.
create function public.engineer_profiles_guard() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') and not public.is_admin() then
    if tg_op = 'INSERT' then
      new.verified := false;
      new.verified_at := null;
    elsif new.verified is distinct from old.verified or new.verified_at is distinct from old.verified_at then
      raise exception 'only the admin verifies engineers' using errcode = '42501';
    end if;
  end if;
  if new.verified and new.verified_at is null then
    new.verified_at := now();
  end if;
  return new;
end;
$$;
create trigger engineer_profiles_guard before insert or update on engineer_profiles
  for each row execute function public.engineer_profiles_guard();

-- Verifying an engineer also gives the profile the engineer role.
create function public.verify_engineer(p_id uuid, p_verified boolean) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'admin only' using errcode = '42501';
  end if;
  update public.engineer_profiles set verified = p_verified,
    verified_at = case when p_verified then now() else null end
  where id = p_id;
  update public.profiles set role = (case when p_verified then 'engineer' else 'farmer' end)::public.user_role
  where id = p_id and role::text in ('farmer', 'engineer');
end;
$$;

alter table engineer_profiles enable row level security;
create policy engineer_profiles_read on engineer_profiles for select to authenticated
  using (verified or id = (select auth.uid()) or (select public.is_admin()));
create policy engineer_profiles_insert_own on engineer_profiles for insert to authenticated
  with check (id = (select auth.uid()));
create policy engineer_profiles_update_own on engineer_profiles for update to authenticated
  using (id = (select auth.uid()) or (select public.is_admin()))
  with check (id = (select auth.uid()) or (select public.is_admin()));
create policy engineer_profiles_admin_delete on engineer_profiles for delete to authenticated
  using ((select public.is_admin()));

-- ---------------------------------------------------------------------------
-- Consultations

create table consultations (
  id uuid primary key default gen_random_uuid(),
  farmer_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  topic consultation_topic not null,
  question text not null check (length(question) between 3 and 2000),
  -- No foreign keys to the knowledge tables: farms may live only on the
  -- phone, and the case must survive knowledge rows being renamed.
  crop_id text,
  wilayat_id text,
  -- What the app knew when the farmer asked (area, irrigation, soil, water
  -- salinity, planting date...), so the engineer does not have to ask again.
  farm_context jsonb not null default '{}'::jsonb,
  -- Storage paths: consultation-photos/<farmer>/<case>/<n>.jpg
  photo_paths text[] not null default '{}' check (cardinality(photo_paths) <= 3),
  -- Why the app sent it here (3.2 rule): referEngineer / referMinistry and reasons.
  ai_route text,
  ai_reasons text[] not null default '{}',
  ai_candidates jsonb not null default '[]'::jsonb,
  -- The farmer allows the photos to be used to test and train diagnosis.
  training_consent boolean not null default false,
  status consultation_status not null default 'open',
  engineer_id uuid references auth.users(id) on delete set null,
  farmer_rating smallint check (farmer_rating between 1 and 5),
  created_at timestamptz not null default now(),
  claimed_at timestamptz,
  answered_at timestamptz,
  closed_at timestamptz
);
create index consultations_farmer_idx on consultations(farmer_id, created_at desc);
create index consultations_open_idx on consultations(status, created_at) where status = 'open';
create index consultations_engineer_idx on consultations(engineer_id, status);

create function public.can_see_consultation(p_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.consultations c
    where c.id = p_id and (
      c.farmer_id = auth.uid()
      or c.engineer_id = auth.uid()
      or (c.status = 'open' and public.is_engineer())
      or public.is_admin()
    )
  );
$$;

alter table consultations enable row level security;
create policy consultations_read on consultations for select to authenticated
  using (
    farmer_id = (select auth.uid())
    or engineer_id = (select auth.uid())
    or (status = 'open' and (select public.is_engineer()))
    or (select public.is_admin())
  );
-- A farmer opens a case for themself; it always starts open and unassigned.
create policy consultations_insert_own on consultations for insert to authenticated
  with check (
    farmer_id = (select auth.uid()) and status = 'open' and engineer_id is null
    and farmer_rating is null and claimed_at is null and answered_at is null and closed_at is null
  );
-- No update/delete policies: changes go through the functions below.
create policy consultations_admin_delete on consultations for delete to authenticated
  using ((select public.is_admin()));

-- The farmer attaches the uploaded photo paths (only their own folder, only while open).
create function public.set_consultation_photos(p_id uuid, p_paths text[]) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  c public.consultations;
  p text;
begin
  select * into c from public.consultations where id = p_id for update;
  if c.id is null or c.farmer_id is distinct from auth.uid() then
    raise exception 'not your consultation' using errcode = '42501';
  end if;
  if cardinality(p_paths) > 3 then
    raise exception 'at most 3 photos' using errcode = '22023';
  end if;
  foreach p in array coalesce(p_paths, '{}') loop
    if p not like (auth.uid()::text || '/' || p_id::text || '/%') then
      raise exception 'photo outside the case folder' using errcode = '42501';
    end if;
  end loop;
  update public.consultations set photo_paths = coalesce(p_paths, '{}') where id = p_id;
end;
$$;

-- A verified engineer takes an open case.
create function public.claim_consultation(p_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_engineer() then
    raise exception 'verified engineers only' using errcode = '42501';
  end if;
  update public.consultations
     set status = 'claimed', engineer_id = auth.uid(), claimed_at = now()
   where id = p_id and status = 'open';
  if not found then
    raise exception 'already taken or closed' using errcode = 'P0002';
  end if;
end;
$$;

-- The engineer hands a case back to the queue (e.g. outside their specialty).
create function public.release_consultation(p_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update public.consultations
     set status = 'open', engineer_id = null, claimed_at = null
   where id = p_id and engineer_id = auth.uid() and status in ('claimed', 'answered')
     and not exists (select 1 from public.consultation_messages m
                     where m.consultation_id = p_id and m.author_id = auth.uid());
  if not found then
    raise exception 'cannot release this case' using errcode = '42501';
  end if;
end;
$$;

-- The farmer (or the admin) closes a case, optionally rating the answer.
create function public.close_consultation(p_id uuid, p_rating smallint default null) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if p_rating is not null and (p_rating < 1 or p_rating > 5) then
    raise exception 'rating 1 to 5' using errcode = '22023';
  end if;
  update public.consultations
     set status = 'closed', closed_at = now(), farmer_rating = coalesce(p_rating, farmer_rating)
   where id = p_id and status <> 'closed'
     and (farmer_id = auth.uid() or public.is_admin());
  if not found then
    raise exception 'cannot close this case' using errcode = '42501';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- The conversation

create table consultation_messages (
  id uuid primary key default gen_random_uuid(),
  consultation_id uuid not null references consultations(id) on delete cascade,
  author_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  body text not null check (length(body) between 1 and 4000),
  created_at timestamptz not null default now()
);
create index consultation_messages_case_idx on consultation_messages(consultation_id, created_at);

alter table consultation_messages enable row level security;
create policy consultation_messages_read on consultation_messages for select to authenticated
  using (exists (
    select 1 from consultations c
    where c.id = consultation_id
      and (c.farmer_id = (select auth.uid()) or c.engineer_id = (select auth.uid()) or (select public.is_admin()))
  ));
-- Only the farmer and the engineer who claimed it, and never on a closed case.
create policy consultation_messages_insert on consultation_messages for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and exists (
      select 1 from consultations c
      where c.id = consultation_id and c.status in ('claimed', 'answered')
        and (c.farmer_id = (select auth.uid()) or c.engineer_id = (select auth.uid()))
    )
  );

-- The engineer's reply marks the case answered; a farmer's follow-up puts it
-- back in the engineer's list.
create function public.consultation_messages_status() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  update public.consultations c
     set status = case when new.author_id = c.engineer_id then 'answered'::public.consultation_status
                       else 'claimed'::public.consultation_status end,
         answered_at = case when new.author_id = c.engineer_id then coalesce(c.answered_at, now())
                            else c.answered_at end
   where c.id = new.consultation_id and c.status in ('claimed', 'answered');
  return new;
end;
$$;
create trigger consultation_messages_status after insert on consultation_messages
  for each row execute function public.consultation_messages_status();

-- ---------------------------------------------------------------------------
-- What it really was (diagnosis cases)

create table diagnosis_confirmations (
  consultation_id uuid primary key references consultations(id) on delete cascade,
  engineer_id uuid not null references auth.users(id),
  crop_id text,
  outcome diagnosis_outcome not null,
  -- A library pest when outcome = confirmed_pest; free text otherwise.
  pest_id text,
  other_name text check (length(other_name) <= 200),
  ministry_reported boolean not null default false,
  note text check (length(note) <= 2000),
  confirmed_at timestamptz not null default now(),
  constraint diagnosis_pest_when_confirmed check (
    (outcome = 'confirmed_pest') = (pest_id is not null)
  )
);

alter table diagnosis_confirmations enable row level security;
create policy diagnosis_confirmations_read on diagnosis_confirmations for select to authenticated
  using (exists (
    select 1 from consultations c
    where c.id = consultation_id
      and (c.farmer_id = (select auth.uid()) or c.engineer_id = (select auth.uid()) or (select public.is_admin()))
  ));

create function public.confirm_diagnosis(
  p_id uuid, p_outcome diagnosis_outcome, p_pest_id text default null,
  p_other_name text default null, p_ministry_reported boolean default false, p_note text default null
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  c public.consultations;
begin
  select * into c from public.consultations where id = p_id;
  if c.id is null or c.engineer_id is distinct from auth.uid() or not public.is_engineer() then
    raise exception 'only the engineer of this case' using errcode = '42501';
  end if;
  if c.topic <> 'diagnosis' then
    raise exception 'not a diagnosis case' using errcode = '22023';
  end if;
  insert into public.diagnosis_confirmations as d
    (consultation_id, engineer_id, crop_id, outcome, pest_id, other_name, ministry_reported, note)
  values (p_id, auth.uid(), c.crop_id, p_outcome, p_pest_id, p_other_name, p_ministry_reported, p_note)
  on conflict (consultation_id) do update set
    outcome = excluded.outcome, pest_id = excluded.pest_id, other_name = excluded.other_name,
    ministry_reported = excluded.ministry_reported, note = excluded.note, confirmed_at = now();
end;
$$;

-- The evaluation/training set for 3.2: confirmed cases whose farmer agreed.
-- No farmer identity, only the wilayat. Admin only.
create function public.diagnosis_eval_set()
returns table (consultation_id uuid, crop_id text, wilayat_id text, outcome diagnosis_outcome,
               pest_id text, photo_paths text[], ai_candidates jsonb, confirmed_at timestamptz)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'admin only' using errcode = '42501';
  end if;
  return query
    select c.id, c.crop_id, c.wilayat_id, d.outcome, d.pest_id, c.photo_paths, c.ai_candidates, d.confirmed_at
      from public.consultations c
      join public.diagnosis_confirmations d on d.consultation_id = c.id
     where c.training_consent
     order by d.confirmed_at;
end;
$$;

-- ---------------------------------------------------------------------------
-- Grants: signed-in users only; nothing here for anonymous visitors.

revoke all on engineer_profiles, consultations, consultation_messages, diagnosis_confirmations from anon;
grant select, insert, update, delete on engineer_profiles, consultations, consultation_messages,
  diagnosis_confirmations to authenticated;

do $$
declare
  f text;
begin
  foreach f in array array[
    'public.is_engineer()',
    'public.verify_engineer(uuid, boolean)',
    'public.can_see_consultation(uuid)',
    'public.set_consultation_photos(uuid, text[])',
    'public.claim_consultation(uuid)',
    'public.release_consultation(uuid)',
    'public.close_consultation(uuid, smallint)',
    'public.confirm_diagnosis(uuid, diagnosis_outcome, text, text, boolean, text)',
    'public.diagnosis_eval_set()'
  ] loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
  -- Trigger functions are never called directly.
  execute 'revoke execute on function public.engineer_profiles_guard() from public, anon, authenticated';
  execute 'revoke execute on function public.consultation_messages_status() from public, anon, authenticated';
end;
$$;

-- ---------------------------------------------------------------------------
-- Photos: a private bucket. Folder = <farmer uid>/<case id>/. The farmer
-- uploads to their own folder; whoever may see the case may read its photos.
-- Only on Supabase (plain Postgres in tests has no storage schema).

do $$
begin
  if to_regclass('storage.buckets') is null then
    return;
  end if;
  insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('consultation-photos', 'consultation-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
  on conflict (id) do nothing;

  execute $p$
    create policy consultation_photos_upload on storage.objects for insert to authenticated
    with check (
      bucket_id = 'consultation-photos'
      and (storage.foldername(name))[1] = (select auth.uid())::text
    )$p$;
  execute $p$
    create policy consultation_photos_read on storage.objects for select to authenticated
    using (
      bucket_id = 'consultation-photos'
      and (
        (storage.foldername(name))[1] = (select auth.uid())::text
        or public.can_see_consultation(nullif((storage.foldername(name))[2], '')::uuid)
      )
    )$p$;
  execute $p$
    create policy consultation_photos_delete_own on storage.objects for delete to authenticated
    using (
      bucket_id = 'consultation-photos'
      and (storage.foldername(name))[1] = (select auth.uid())::text
    )$p$;
end;
$$;
