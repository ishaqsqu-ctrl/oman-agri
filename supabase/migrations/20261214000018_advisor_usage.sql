-- PLAN 3.3: a daily request count per user for the smart advisor, so the
-- AI bill cannot run away. Only counts are stored, never what was asked.

create table advisor_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  requests integer not null default 0 check (requests >= 0),
  primary key (user_id, day)
);

alter table advisor_usage enable row level security;
-- A user may read their own counts; nobody writes directly.
create policy advisor_usage_read_own on advisor_usage for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()));
revoke all on advisor_usage from anon;
revoke insert, update, delete on advisor_usage from authenticated;
grant select on advisor_usage to authenticated;

-- Takes one request from today's allowance (Oman date). Returns what is left
-- after this one; negative means the limit was already reached (and nothing
-- is counted).
create function public.advisor_take_quota(p_limit integer) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  today date := (now() at time zone 'Asia/Muscat')::date;
  used integer;
begin
  if auth.uid() is null then
    raise exception 'sign in required' using errcode = '42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 1000 then
    raise exception 'bad limit' using errcode = '22023';
  end if;
  insert into public.advisor_usage as u (user_id, day, requests)
  values (auth.uid(), today, 1)
  on conflict (user_id, day) do update set requests = u.requests + 1
    where u.requests < p_limit
  returning requests into used;
  if used is null then
    return -1;
  end if;
  return p_limit - used;
end;
$$;

revoke execute on function public.advisor_take_quota(integer) from public, anon;
grant execute on function public.advisor_take_quota(integer) to authenticated;
