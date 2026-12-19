"""PLAN step 1.1: farms, plots and their data, and who may see them.

Two farmers, A and B. Each must see and change only their own farm and
everything under it (SPEC §2, CLAUDE.md), and the database must refuse data
that is physically impossible.
"""
import uuid

import psycopg
import pytest
from supabase.tests.conftest import as_role

A = str(uuid.uuid4())
B = str(uuid.uuid4())
ADMIN = str(uuid.uuid4())

# A 100 m × 100 m square near Nizwa (degrees per metre at 22.9° N).
LAT, LON = 22.93, 57.53
DLAT = 100 / 110_574
DLON = 100 / 102_660
SQUARE = (
    f"SRID=4326;POLYGON(({LON} {LAT},{LON + DLON} {LAT},{LON + DLON} {LAT + DLAT},"
    f"{LON} {LAT + DLAT},{LON} {LAT}))"
)


def _users(db):
    for uid in (A, B, ADMIN):
        db.execute("insert into auth.users(id) values (%s)", [uid])
    db.execute("update profiles set role = 'admin' where id = %s", [ADMIN])


def _farm(db, owner, name="مزرعة"):
    """A farm with one plot, a soil profile, a water test, a schedule and a task."""
    farm = db.execute(
        "insert into farms(owner_id, name, location) values (%s, %s, %s) returning id",
        [owner, name, f"SRID=4326;POINT({LON} {LAT})"],
    ).fetchone()[0]
    plot = db.execute(
        "insert into plots(farm_id, name, boundary) values (%s, 'قطعة 1', %s) returning id",
        [farm, SQUARE],
    ).fetchone()[0]
    db.execute("insert into irrigation_systems(plot_id, method) values (%s, 'drip')", [plot])
    db.execute(
        "insert into soil_profiles(plot_id, level, confidence, texture) values (%s, 'description', 'medium', 'loam')",
        [plot],
    )
    db.execute("insert into water_tests(farm_id, source, ec_dsm) values (%s, 'well', 2.1)", [farm])
    sched = db.execute(
        "insert into schedules(plot_id, kind, confidence, engine_version) "
        "values (%s, 'irrigation', 'estimate', '0.1.0') returning id",
        [plot],
    ).fetchone()[0]
    db.execute(
        "insert into schedule_items(schedule_id, period_start, period_end, litres_per_plant) "
        "values (%s, '2026-12-01', '2026-12-07', 100)",
        [sched],
    )
    db.execute(
        "insert into tasks(owner_id, plot_id, kind, due_on) values (%s, %s, 'irrigation', '2026-12-01')",
        [owner, plot],
    )
    return farm, plot


OWNED_TABLES = [
    "farms", "plots", "irrigation_systems", "soil_profiles",
    "water_tests", "schedules", "schedule_items", "tasks",
]


def test_area_is_computed_from_the_drawn_boundary(db):
    _users(db)
    _, plot = _farm(db, A)
    area = db.execute("select area_m2 from plots where id = %s", [plot]).fetchone()[0]
    assert 9_800 < float(area) < 10_200  # 1 hectare, within 2%


def test_a_plot_needs_a_boundary_or_an_area(db):
    _users(db)
    farm, _ = _farm(db, A)
    with pytest.raises(psycopg.errors.CheckViolation):
        db.execute("insert into plots(farm_id, name) values (%s, 'بلا مساحة')", [farm])


def test_each_farmer_sees_only_their_own_data(db):
    _users(db)
    _farm(db, A, "مزرعة أ")
    _farm(db, B, "مزرعة ب")
    for who in (A, B):
        with as_role(db, "authenticated", who):
            for table in OWNED_TABLES:
                n = db.execute(f"select count(*) from {table}").fetchone()[0]
                assert n == 1, f"{table}: farmer sees {n} rows, expected only their own"
            names = [r[0] for r in db.execute("select name from farms").fetchall()]
            assert names == (["مزرعة أ"] if who == A else ["مزرعة ب"])


def test_anonymous_visitors_see_no_farm_data(db):
    _users(db)
    _farm(db, A)
    with as_role(db, "anon"):
        for table in OWNED_TABLES:
            assert db.execute(f"select count(*) from {table}").fetchone()[0] == 0


def test_a_farmer_cannot_add_to_or_change_someone_elses_farm(db):
    _users(db)
    farm_a, plot_a = _farm(db, A)
    with as_role(db, "authenticated", B):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into plots(farm_id, name, area_m2) values (%s, 'x', 10)", [farm_a])
    with as_role(db, "authenticated", B):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into water_tests(farm_id, source, ec_dsm) values (%s, 'well', 1)", [farm_a])
    with as_role(db, "authenticated", B):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute(
                "insert into tasks(owner_id, plot_id, kind, due_on) values (%s, %s, 'irrigation', '2026-12-01')",
                [B, plot_a],
            )
    with as_role(db, "authenticated", B):
        # Invisible rows cannot be updated or deleted: nothing happens.
        assert db.execute("update plots set name = 'مسروق' where id = %s", [plot_a]).rowcount == 0
        assert db.execute("delete from farms where id = %s", [farm_a]).rowcount == 0
    assert db.execute("select name from plots where id = %s", [plot_a]).fetchone()[0] == "قطعة 1"


def test_a_farmer_cannot_create_a_farm_for_someone_else(db):
    _users(db)
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into farms(owner_id, name) values (%s, 'لغيري')", [B])


def test_a_plot_cannot_be_moved_into_someone_elses_farm(db):
    _users(db)
    _, plot_a = _farm(db, A)
    farm_b, _ = _farm(db, B)
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("update plots set farm_id = %s where id = %s", [farm_b, plot_a])


def test_owner_defaults_to_the_signed_in_farmer(db):
    _users(db)
    with as_role(db, "authenticated", A):
        db.execute("insert into farms(name) values ('مزرعتي')")
        owner = db.execute("select owner_id from farms").fetchone()[0]
    assert str(owner) == A


def test_impossible_soil_values_are_refused(db):
    _users(db)
    _, plot = _farm(db, A)
    bad = [
        # sand + silt + clay must add up to about 100%
        "insert into soil_profiles(plot_id, level, confidence, sand_pct, silt_pct, clay_pct) "
        "values (%s, 'lab', 'precise', 60, 30, 30)",
        # field capacity must be above the wilting point
        "insert into soil_profiles(plot_id, level, confidence, field_capacity, wilting_point) "
        "values (%s, 'lab', 'precise', 0.10, 0.20)",
        # pH is between 0 and 14
        "insert into soil_profiles(plot_id, level, confidence, ph) values (%s, 'lab', 'precise', 15)",
    ]
    for sql in bad:
        db.execute("savepoint s")
        with pytest.raises(psycopg.errors.CheckViolation):
            db.execute(sql, [plot])
        db.execute("rollback to savepoint s")


def test_weather_is_read_by_farmers_but_written_only_by_the_server(db):
    _users(db)
    db.execute(
        "insert into weather_cache(cell, day, source, tmax_c, et0_mm) values ('22.9,57.5', '2026-12-01', 'open-meteo', 28, 5.1)"
    )
    with as_role(db, "authenticated", A):
        assert db.execute("select count(*) from weather_cache").fetchone()[0] == 1
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute(
                "insert into weather_cache(cell, day, source) values ('x', '2026-12-01', 'fake')"
            )


def test_crop_water_parameters_follow_the_review_rule(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('fao56', 'FAO 56', 'FAO', 'fao')")
    db.execute(
        "insert into crops(id, name_ar, name_en, categories, source_id) values "
        "('tomato', 'طماطم', 'Tomato', '{vegetable}', 'fao56')"
    )
    db.execute(
        "insert into crop_water_params(crop_id, root_depth_min_m, root_depth_max_m, depletion_p, source_id, source_page) "
        "values ('tomato', 0.7, 1.5, 0.40, 'fao56', 'Table 22')"
    )
    with as_role(db, "anon"):
        assert db.execute("select count(*) from crop_water_params").fetchone()[0] == 0  # draft
    with as_role(db, "authenticated", A):
        # Farmers cannot see drafts, so they cannot change them...
        assert db.execute("update crop_water_params set depletion_p = 0.9").rowcount == 0
    with as_role(db, "authenticated", A):
        # ...nor add scientific values of their own.
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into crop_water_params(crop_id, source_id) values ('tomato', 'fao56')")
    # Publishing needs a named reviewer and date.
    with pytest.raises(psycopg.errors.CheckViolation):
        db.execute("update crop_water_params set status = 'published'")


def test_settings_are_readable_and_only_admins_change_them(db):
    _users(db)
    with as_role(db, "anon"):
        row = db.execute("select value from app_settings where key = 'oman_met_api_url'").fetchone()
        assert row == (None,)  # still to be granted by the Omani Meteorology
    with as_role(db, "authenticated", A):
        assert db.execute("update app_settings set value = '4300' where key = 'feddan_m2'").rowcount == 0
    with as_role(db, "authenticated", ADMIN):
        assert db.execute("update app_settings set value = '4200' where key = 'feddan_m2'").rowcount == 1


def test_field_trial_flags_follow_the_review_rule(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('project_spec', 'Spec', 'Project', 'other')")
    db.execute(
        "insert into crops(id, name_ar, name_en, categories, source_id) values "
        "('strawberry', 'فراولة', 'Strawberry', '{fruit}', 'project_spec')"
    )
    db.execute("insert into crop_field_trials(crop_id, note_ar, source_id) values ('strawberry', 'شتاءً', 'project_spec')")
    with as_role(db, "anon"):
        assert db.execute("select count(*) from crop_field_trials").fetchone()[0] == 0  # draft
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into crop_field_trials(crop_id, source_id) values ('strawberry', 'project_spec')")
    db.execute("savepoint s")
    with pytest.raises(psycopg.errors.CheckViolation):
        db.execute("update crop_field_trials set status = 'published'")
    db.execute("rollback to savepoint s")
    db.execute("update crop_field_trials set status = 'published', reviewed_by = 'Owner', reviewed_at = now()")
    with as_role(db, "anon"):
        assert db.execute("select note_ar from crop_field_trials").fetchone()[0] == 'شتاءً'


def test_planting_windows_follow_the_review_rule(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('project_spec', 'Spec', 'Project', 'other')")
    db.execute(
        "insert into crops(id, name_ar, name_en, categories, source_id) values "
        "('potato', 'بطاطس', 'Potato', '{vegetable}', 'project_spec')"
    )
    db.execute(
        "insert into crop_planting_windows(crop_id, region, start_month, start_day, end_month, end_day, source_id) "
        "values ('potato', 'oman', 11, 15, 12, 15, 'project_spec')"
    )
    with as_role(db, "anon"):
        assert db.execute("select count(*) from crop_planting_windows").fetchone()[0] == 0  # draft
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute(
                "insert into crop_planting_windows(crop_id, region, start_month, start_day, end_month, end_day, "
                "source_id) values ('potato', 'muscat', 1, 1, 2, 1, 'project_spec')"
            )
    for bad in ("start_month = 13", "end_day = 0"):
        db.execute("savepoint s")
        with pytest.raises(psycopg.errors.CheckViolation):
            db.execute(f"update crop_planting_windows set {bad}")
        db.execute("rollback to savepoint s")
    db.execute("savepoint s")
    with pytest.raises(psycopg.errors.CheckViolation):
        db.execute("update crop_planting_windows set status = 'published'")
    db.execute("rollback to savepoint s")
    db.execute("update crop_planting_windows set status = 'published', reviewed_by = 'Owner', reviewed_at = now()")
    with as_role(db, "anon"):
        assert db.execute("select start_month, end_month from crop_planting_windows").fetchone() == (11, 12)


def test_crop_chill_follows_the_review_rule(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('project_spec', 'Spec', 'Project', 'other')")
    db.execute(
        "insert into crops(id, name_ar, name_en, categories, source_id) values "
        "('walnut', 'جوز', 'Walnut', '{fruit}', 'project_spec')"
    )
    db.execute("insert into crop_chill(crop_id, chill_hours_min, source_id) values ('walnut', 400, 'project_spec')")
    with as_role(db, "anon"):
        assert db.execute("select count(*) from crop_chill").fetchone()[0] == 0  # draft
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into crop_chill(crop_id, chill_hours_min, source_id) values ('walnut', 1, 'project_spec')")
    db.execute("savepoint s")
    with pytest.raises(psycopg.errors.CheckViolation):
        db.execute("update crop_chill set chill_hours_min = 9000")
    db.execute("rollback to savepoint s")
    db.execute("savepoint s")
    with pytest.raises(psycopg.errors.CheckViolation):
        db.execute("update crop_chill set status = 'published'")
    db.execute("rollback to savepoint s")
    db.execute("update crop_chill set status = 'published', reviewed_by = 'Owner', reviewed_at = now()")
    with as_role(db, "anon"):
        assert db.execute("select chill_hours_min from crop_chill").fetchone()[0] == 400


def test_app_sync_payload_is_accepted_as_the_rest_api_sends_it(db):
    """The app sends EWKT strings in JSON (farm_record.dart); PostgREST turns
    JSON into rows with json_populate_record, so the same path is used here."""
    _users(db)
    import json
    with as_role(db, "authenticated", A):
        farm = db.execute(
            "insert into farms(name, location) select name, location "
            "from json_populate_record(null::farms, %s::json) returning id",
            (json.dumps({"name": "مزرعتي", "location": "SRID=4326;POINT(57.5 23.0)"}),),
        ).fetchone()[0]
        ring = "SRID=4326;POLYGON((57.53 22.93,57.5309748 22.93,57.5309748 22.9309037,57.53 22.9309037,57.53 22.93))"
        area = db.execute(
            "insert into plots(farm_id, name, boundary) select farm_id, name, boundary "
            "from json_populate_record(null::plots, %s::json) returning area_m2",
            (json.dumps({"farm_id": str(farm), "name": "x", "boundary": ring}),),
        ).fetchone()[0]
        # The same 100 m square the engine test uses: PostGIS 10 006.9 m².
        assert abs(float(area) - 10006.9) < 0.2


def test_banned_pesticides_are_public_and_the_feddan_is_set(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('mafw_160_2023', 'MD 160/2023', 'MAFWR', 'ministry')")
    db.execute(
        "insert into banned_pesticides(seq, common_name, status, source_id, reviewed_by, reviewed_at) "
        "values (6, 'Acephate', 'published', 'mafw_160_2023', 'Owner', now())"
    )
    with as_role(db, "anon"):
        assert db.execute("select common_name from banned_pesticides").fetchone()[0] == 'Acephate'
        assert float(db.execute("select value from app_settings where key = 'feddan_m2'").fetchone()[0]) == 4200
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into banned_pesticides(seq, common_name, source_id) values (999, 'x', 'mafw_160_2023')")


def test_store_refuses_a_prohibited_pesticide(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('mafw_160_2023', 'MD 160/2023', 'MAFWR', 'ministry')")
    db.execute(
        "insert into banned_pesticides(seq, common_name, status, source_id, reviewed_by, reviewed_at) "
        "values (6, 'Acephate', 'published', 'mafw_160_2023', 'Owner', now()), "
        "(7, 'Acifluorfen (sodium salt) [Acifluorfen-sodium]', 'published', 'mafw_160_2023', 'Owner', now())"
    )
    db.execute("insert into governorates(id, name_ar, name_en, source_id) select 'muscat','مسقط','Muscat', id from sources limit 1")
    db.execute("insert into wilayats(id, governorate_id, name_ar, name_en, source_id) select 'seeb','muscat','السيب','Seeb', id from sources limit 1")
    shop = db.execute(
        "insert into shops(owner_id, name, wilayat_id, phone, status) values (%s, 'محل', 'seeb', '99999999', 'approved') returning id",
        (A,),
    ).fetchone()[0]
    db.execute("savepoint s")
    for ai in ('Acephate', 'acifluorfen'):
        with pytest.raises(psycopg.errors.CheckViolation):
            db.execute(
                "insert into shop_products(shop_id, name, category, active_ingredient) values (%s, 'x', 'pesticide', %s)",
                (shop, ai),
            )
        db.execute("rollback to savepoint s")
    db.execute(
        "insert into shop_products(shop_id, name, category, active_ingredient, label_dose, dose_basis, phi_days) "
        "values (%s, 'Abamectin 1.8', 'pesticide', 'Abamectin', 0.5, 'per_litre', 7)",
        (shop,),
    )


def test_pest_library_follows_the_review_rule(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('fao_ppp217', 'GAP', 'FAO', 'fao')")
    db.execute(
        "insert into crops(id, name_ar, name_en, categories, source_id) values "
        "('tomato', 'طماطم', 'Tomato', '{vegetable}', 'fao_ppp217')"
    )
    db.execute(
        "insert into pests(id, name_ar, name_en, kind, source_id) values "
        "('tuta_absoluta', 'توتا', 'Tuta', 'insect', 'fao_ppp217')"
    )
    db.execute(
        "insert into crop_pests(crop_id, pest_id, active_months, source_id) values "
        "('tomato', 'tuta_absoluta', '{1,2,12}', 'fao_ppp217')"
    )
    with as_role(db, "anon"):
        assert db.execute("select count(*) from pests").fetchone()[0] == 0  # draft
        assert db.execute("select count(*) from crop_pests").fetchone()[0] == 0
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into pests(id, name_ar, name_en, kind, source_id) "
                       "values ('x', 'س', 'x', 'insect', 'fao_ppp217')")
    for bad in (
        "update crop_pests set active_months = '{13}'",
        "update pests set kind = 'weed'",
        "update pests set referral = 'ministry'",  # a referral needs its reason
        "update pests set status = 'published'",  # publishing needs a reviewer and date
    ):
        db.execute("savepoint s")
        with pytest.raises(psycopg.errors.CheckViolation):
            db.execute(bad)
        db.execute("rollback to savepoint s")
    db.execute("update pests set status = 'published', reviewed_by = 'Owner', reviewed_at = now()")
    db.execute("update crop_pests set status = 'published', reviewed_by = 'Owner', reviewed_at = now()")
    with as_role(db, "anon"):
        assert db.execute("select active_months from crop_pests").fetchone()[0] == [1, 2, 12]

def test_research_library_follows_the_review_rule(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('project_spec', 'Spec', 'Project', 'other')")
    db.execute("insert into research_library(id, title, doi, source_id) values ('p1', 'Dubas', '10.1/x', 'project_spec')")
    with as_role(db, "anon"):
        assert db.execute("select count(*) from research_library").fetchone()[0] == 0  # draft
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into research_library(id, title, source_id) values ('p2', 'X', 'project_spec')")
    for bad in ("doi = 'x'", "url = 'http://x'", "open_access = 'maybe'", "status = 'published'"):
        db.execute("savepoint s")
        with pytest.raises(psycopg.errors.CheckViolation):
            db.execute(f"update research_library set {bad}")
        db.execute("rollback to savepoint s")
    db.execute("update research_library set status = 'published', reviewed_by = 'Owner', reviewed_at = now()")
    with as_role(db, "anon"):
        assert db.execute("select title from research_library").fetchone()[0] == "Dubas"


def test_innovative_practices_follow_the_review_rule(db):
    _users(db)
    db.execute("insert into sources(id, title, publisher, type) values ('project_spec', 'Spec', 'Project', 'other')")
    db.execute("insert into innovative_practices(id, kind, title_ar, title_en, summary_ar, summary_en, source_id)"
               " values ('x1', 'rotation', 'دورة', 'Rotation', 'ملخص', 'Summary', 'project_spec')")
    with as_role(db, "anon"):
        assert db.execute("select count(*) from innovative_practices").fetchone()[0] == 0  # draft
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into innovative_practices(id, kind, title_ar, title_en, summary_ar, summary_en,"
                       " source_id) values ('x2', 'rotation', 'a', 'a', 'a', 'a', 'project_spec')")
    for bad in ("kind = 'magic'", "status = 'published'"):
        db.execute("savepoint s")
        with pytest.raises(psycopg.errors.CheckViolation):
            db.execute(f"update innovative_practices set {bad}")
        db.execute("rollback to savepoint s")
    db.execute("update innovative_practices set status = 'published', reviewed_by = 'Owner', reviewed_at = now()")
    with as_role(db, "anon"):
        assert db.execute("select title_en from innovative_practices").fetchone()[0] == "Rotation"
