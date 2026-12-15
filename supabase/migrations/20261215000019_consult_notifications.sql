-- Task: tell the engineer about a new consultation, and the farmer about a reply.
--
-- Two parts:
-- 1. user_notifications: one row per person to tell. Written only by triggers,
--    read by the person it is for. The app shows unread dots and counts from
--    it, so this works today with no push service.
-- 2. device_tokens: where to push (Firebase / Huawei). The `notify-push` edge
--    function sends unsent rows once the owner adds the push credentials.
--
-- What a notification says stays generic ("a new question about irrigation"):
-- no farmer name, place or question text leaves the database in a push.

create table user_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('consult_new', 'consult_claimed', 'consult_reply')),
  consultation_id uuid not null references consultations(id) on delete cascade,
  topic consultation_topic not null,
  -- true: tell them as the farmer who asked; false: as an engineer.
  as_farmer boolean not null,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  push_sent_at timestamptz,
  push_error text
);
create index user_notifications_unread_idx on user_notifications(user_id) where read_at is null;
create index user_notifications_push_idx on user_notifications(created_at) where push_sent_at is null and push_error is null;

alter table user_notifications enable row level security;
-- Read your own. No insert, update or delete from the app: triggers write,
-- mark_notifications_read() marks, the push function uses the service role.
create policy user_notifications_read_own on user_notifications for select to authenticated
  using (user_id = (select auth.uid()));

create table device_tokens (
  token text primary key check (length(token) between 10 and 4096),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform text not null check (platform in ('fcm', 'hms')),
  locale text not null default 'ar' check (locale in ('ar', 'en')),
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on device_tokens(user_id);

alter table device_tokens enable row level security;
create policy device_tokens_own on device_tokens for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Who to tell

-- New case: every verified engineer (the queue is shared).
create function public.notify_consultation_new() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.user_notifications(user_id, kind, consultation_id, topic, as_farmer)
  select e.id, 'consult_new', new.id, new.topic, false
    from public.engineer_profiles e
    join public.profiles p on p.id = e.id
   where e.verified and p.role::text = 'engineer' and e.id <> new.farmer_id;
  return new;
end;
$$;
create trigger consultations_notify_new after insert on consultations
  for each row execute function public.notify_consultation_new();

-- Claimed: tell the farmer, and clear the other engineers' "new" items,
-- since the case has left the queue. Released back to the queue: tell the
-- engineers again.
create function public.notify_consultation_status() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if old.status = 'open' and new.status = 'claimed' then
    insert into public.user_notifications(user_id, kind, consultation_id, topic, as_farmer)
    values (new.farmer_id, 'consult_claimed', new.id, new.topic, true);
    update public.user_notifications
       set read_at = now()
     where consultation_id = new.id and kind = 'consult_new' and read_at is null;
  elsif old.status <> 'open' and new.status = 'open' then
    insert into public.user_notifications(user_id, kind, consultation_id, topic, as_farmer)
    select e.id, 'consult_new', new.id, new.topic, false
      from public.engineer_profiles e
      join public.profiles p on p.id = e.id
     where e.verified and p.role::text = 'engineer' and e.id <> new.farmer_id
       and e.id is distinct from old.engineer_id;
  end if;
  return new;
end;
$$;
create trigger consultations_notify_status after update of status on consultations
  for each row execute function public.notify_consultation_status();

-- A message: tell the other side.
create function public.notify_consultation_message() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  c public.consultations;
  target uuid;
begin
  select * into c from public.consultations where id = new.consultation_id;
  target := case when new.author_id = c.farmer_id then c.engineer_id else c.farmer_id end;
  if target is not null and target <> new.author_id then
    insert into public.user_notifications(user_id, kind, consultation_id, topic, as_farmer)
    values (target, 'consult_reply', c.id, c.topic, target = c.farmer_id);
  end if;
  return new;
end;
$$;
create trigger consultation_messages_notify after insert on consultation_messages
  for each row execute function public.notify_consultation_message();

-- Opening a case marks its notifications read; no argument marks them all.
create function public.mark_notifications_read(p_consultation uuid default null) returns integer
language sql security definer set search_path = ''
as $$
  with done as (
    update public.user_notifications
       set read_at = now()
     where user_id = auth.uid() and read_at is null
       and (p_consultation is null or consultation_id = p_consultation)
    returning 1
  )
  select count(*)::integer from done;
$$;

do $$
begin
  execute 'revoke execute on function public.mark_notifications_read(uuid) from public, anon';
  execute 'grant execute on function public.mark_notifications_read(uuid) to authenticated';
  execute 'revoke execute on function public.notify_consultation_new() from public, anon, authenticated';
  execute 'revoke execute on function public.notify_consultation_status() from public, anon, authenticated';
  execute 'revoke execute on function public.notify_consultation_message() from public, anon, authenticated';
end;
$$;
