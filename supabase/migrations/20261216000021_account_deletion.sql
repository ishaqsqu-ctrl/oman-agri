-- In-app account deletion (store requirement, task 4.4).
-- Deleting an auth user already cascades every farmer-owned row. The one
-- reference that blocked deletion was diagnosis_confirmations.engineer_id:
-- an engineer who confirmed cases could not delete their account. The
-- confirmation stays (it feeds the pest map) but forgets who wrote it.

alter table diagnosis_confirmations
  alter column engineer_id drop not null;

alter table diagnosis_confirmations
  drop constraint if exists diagnosis_confirmations_engineer_id_fkey;

alter table diagnosis_confirmations
  add constraint diagnosis_confirmations_engineer_id_fkey
  foreign key (engineer_id) references auth.users(id) on delete set null;
