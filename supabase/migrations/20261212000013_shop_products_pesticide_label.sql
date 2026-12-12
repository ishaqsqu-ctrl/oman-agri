-- Pesticides in the store carry their label (SPEC §8; CLAUDE.md rule 3): the
-- active ingredient, the label dose, the pre-harvest interval (PHI), the
-- re-entry time, the rain-free time, the IRAC/FRAC group and the pack size.
-- A prohibited active ingredient (Ministerial Decision 160/2023, List A) is
-- refused by the database itself.
alter table shop_products
  add column active_ingredient text check (active_ingredient is null or char_length(active_ingredient) <= 120),
  add column label_dose numeric check (label_dose is null or (label_dose > 0 and label_dose <= 100000)),
  add column dose_basis text check (dose_basis is null or dose_basis in ('per_litre', 'per_hectare')),
  add column phi_days int check (phi_days is null or phi_days between 0 and 365),
  add column rei_hours int check (rei_hours is null or rei_hours between 0 and 720),
  add column rain_free_hours int check (rain_free_hours is null or rain_free_hours between 0 and 72),
  add column moa_group text check (moa_group is null or char_length(moa_group) <= 12),
  add column pack_size numeric check (pack_size is null or (pack_size > 0 and pack_size <= 1000000)),
  add column pack_unit text check (pack_unit is null or pack_unit in ('ml', 'g'));

-- Normalised name: lower-case letters and digits only.
create function public.norm_ai(t text) returns text
language sql immutable set search_path = ''
as $$ select regexp_replace(lower(coalesce(t, '')), '[^a-z0-9]', '', 'g') $$;

create function public.refuse_banned_pesticide() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.category = 'pesticide' and new.active_ingredient is not null and exists (
       select 1 from public.banned_pesticides b
        where public.norm_ai(split_part(split_part(b.common_name, ' (', 1), ' [', 1)) = public.norm_ai(new.active_ingredient)
           or public.norm_ai(b.common_name) = public.norm_ai(new.active_ingredient)) then
    raise exception 'prohibited pesticide in Oman (Ministerial Decision 160/2023)'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
create trigger shop_products_refuse_banned
  before insert or update on shop_products
  for each row execute function public.refuse_banned_pesticide();
