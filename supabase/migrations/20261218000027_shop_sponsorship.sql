-- Paid placement for shops (SPEC §17, owner's description 18 Dec 2026).
-- Payment only moves a shop up the shop directory and shows «ممول». It never
-- changes what the app recommends: the product, the dose, the cheapest shop
-- for a season's needs, or search results sorted by price (app tests guard
-- this). Only the admin sets it, after payment, until a date.
alter table public.shops add column sponsored_until date;

comment on column public.shops.sponsored_until is
  'Paid placement in the shop directory until this day (inclusive); admin only. Never affects recommendations.';

drop policy shops_insert_own on public.shops;
create policy shops_insert_own on public.shops for insert to authenticated
  with check (owner_id = (select auth.uid()) and status = 'pending' and not is_demo
              and sponsored_until is null);

create or replace function public.guard_shop_privileged_columns() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if current_user in ('anon', 'authenticated') and not public.is_admin()
     and (new.status is distinct from old.status
          or new.is_demo is distinct from old.is_demo
          or new.owner_id is distinct from old.owner_id
          or new.sponsored_until is distinct from old.sponsored_until) then
    raise exception 'only an admin can change status, demo flag, owner or sponsorship'
      using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;
