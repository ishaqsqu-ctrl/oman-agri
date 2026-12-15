-- Task 4.2: the wilayat infestation map (SPEC §8 "خريطة الإصابات").
--
-- What farmers see: diagnoses an engineer CONFIRMED, counted per wilayat and
-- pest. No farmer, farm, point, photo or question ever leaves the database:
-- the only place is the wilayat the case was asked from.
--
-- Pests the library sends to the Ministry (quarantine / not recorded in Oman,
-- referral = 'ministry') are left out: an official alert for them is the
-- Ministry's to give, not the app's.
--
-- Farmers whose synced farm is in the same wilayat get one notification per
-- pest a week ("a confirmed infestation in your wilayat"), through the same
-- user_notifications rows and push function as consultations.

-- ---------------------------------------------------------------------------
-- The map

create function public.pest_map(p_days integer default 30)
returns table (wilayat_id text, pest_id text, pest_name_ar text, pest_name_en text, cases integer, last_seen date)
language sql stable security definer set search_path = ''
as $$
  -- The name comes with the row: an engineer confirmed the pest, even while
  -- its library page is still a draft the app does not show.
  select c.wilayat_id, d.pest_id, p.name_ar, p.name_en, count(*)::integer, max(d.confirmed_at)::date
    from public.diagnosis_confirmations d
    join public.consultations c on c.id = d.consultation_id
    left join public.pests p on p.id = d.pest_id
   where d.outcome = 'confirmed_pest'
     and c.wilayat_id is not null
     and p.referral is distinct from 'ministry'
     and d.confirmed_at >= now() - make_interval(days => least(greatest(coalesce(p_days, 30), 1), 365))
   group by c.wilayat_id, d.pest_id, p.name_ar, p.name_en
   order by 5 desc, 1, 2;
$$;

-- ---------------------------------------------------------------------------
-- "In your wilayat" notifications

alter table public.user_notifications
  alter column consultation_id drop not null,
  alter column topic drop not null,
  add column pest_id text,
  add column wilayat_id text,
  drop constraint user_notifications_kind_check,
  add constraint user_notifications_kind_check
    check (kind in ('consult_new', 'consult_claimed', 'consult_reply', 'pest_nearby')),
  add constraint user_notifications_shape check (
    case when kind = 'pest_nearby'
      then pest_id is not null and wilayat_id is not null and consultation_id is null
      else consultation_id is not null and topic is not null
    end
  );

create function public.notify_pest_nearby() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  w text;
  asker uuid;
begin
  if new.outcome <> 'confirmed_pest' or new.pest_id is null then
    return new;
  end if;
  if tg_op = 'UPDATE' and old.outcome = new.outcome and old.pest_id is not distinct from new.pest_id then
    return new;
  end if;
  if exists (select 1 from public.pests p where p.id = new.pest_id and p.referral = 'ministry') then
    return new;
  end if;
  select c.wilayat_id, c.farmer_id into w, asker from public.consultations c where c.id = new.consultation_id;
  if w is null then
    return new;
  end if;
  insert into public.user_notifications(user_id, kind, pest_id, wilayat_id, as_farmer)
  select distinct f.owner_id, 'pest_nearby', new.pest_id, w, true
    from public.farms f
   where f.wilayat_id = w
     and f.owner_id <> asker
     and not exists (
       select 1 from public.user_notifications n
        where n.user_id = f.owner_id and n.kind = 'pest_nearby'
          and n.pest_id = new.pest_id and n.wilayat_id = w
          and n.created_at > now() - interval '7 days'
     );
  return new;
end;
$$;

create trigger diagnosis_confirmations_pest_nearby
  after insert or update of outcome, pest_id on public.diagnosis_confirmations
  for each row execute function public.notify_pest_nearby();

-- Opening the map marks the alerts read.
create function public.mark_pest_alerts_read() returns integer
language sql security definer set search_path = ''
as $$
  with done as (
    update public.user_notifications
       set read_at = now()
     where user_id = auth.uid() and read_at is null and kind = 'pest_nearby'
    returning 1
  )
  select count(*)::integer from done;
$$;

do $$
begin
  -- Aggregates only: open to visitors who have not signed in.
  execute 'revoke execute on function public.pest_map(integer) from public';
  execute 'grant execute on function public.pest_map(integer) to anon, authenticated';
  execute 'revoke execute on function public.mark_pest_alerts_read() from public, anon';
  execute 'grant execute on function public.mark_pest_alerts_read() to authenticated';
  execute 'revoke execute on function public.notify_pest_nearby() from public, anon, authenticated';
end;
$$;
