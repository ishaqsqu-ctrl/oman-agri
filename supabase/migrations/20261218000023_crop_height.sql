-- Mean maximum crop height h (FAO-56 Table 12), research merge step 3.
-- The calc engine needs h to correct Table 12's Kc mid and Kc end for Oman's
-- drier, windier climate (FAO-56 eq. 62 and 65). Table 12 gives some
-- heights as a range (e.g. olives 3-5 m), so both ends are kept.
alter table crop_water_params
  add column crop_height_min_m numeric check (crop_height_min_m > 0 and crop_height_min_m <= 40),
  add column crop_height_max_m numeric check (crop_height_max_m > 0 and crop_height_max_m <= 40),
  add constraint crop_water_params_height check (
    (crop_height_min_m is null) = (crop_height_max_m is null)
    and (crop_height_min_m is null or crop_height_max_m >= crop_height_min_m));
