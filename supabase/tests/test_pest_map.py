"""4.2 Wilayat infestation map: confirmed cases, counted per wilayat and pest,
with nothing personal; farmers with a farm in the wilayat are told once a week."""
import uuid

import psycopg
import pytest

from supabase.tests.conftest import as_role
from supabase.tests.test_consultations import A, B, E, U, _setup

C = str(uuid.uuid4())  # a farmer with a farm in the same wilayat as A


def _knowledge(db):
    db.execute("insert into sources(id, title, publisher, type) values ('s', 't', 'p', 'other')")
    db.execute("insert into governorates(id, name_ar, name_en, source_id) values ('dakhiliyah', 'الداخلية', 'Ad Dakhiliyah', 's')")
    for w in ("nizwa", "bahla"):
        db.execute("insert into wilayats(id, governorate_id, name_ar, name_en, source_id) values (%s, 'dakhiliyah', %s, %s, 's')", [w, w, w])
    db.execute("insert into pests(id, name_ar, name_en, kind, source_id) values ('dubas_bug', 'الدوباس', 'Dubas bug', 'insect', 's')")
    db.execute(
        "insert into pests(id, name_ar, name_en, kind, source_id, referral, referral_reason_ar) "
        "values ('fall_armyworm', 'دودة الحشد', 'Fall armyworm', 'insect', 's', 'ministry', 'آفة حجرية')"
    )


def _farm(db, owner, wilayat):
    with as_role(db, "authenticated", owner):
        db.execute("insert into farms(name, wilayat_id) values ('مزرعة', %s)", [wilayat])


def _case(db, farmer, wilayat, pest, outcome="confirmed_pest"):
    with as_role(db, "authenticated", farmer):
        cid = db.execute(
            "insert into consultations(topic, question, crop_id, wilayat_id) "
            "values ('diagnosis', 'أوراق النخلة عليها مادة لزجة', 'date_palm', %s) returning id",
            [wilayat],
        ).fetchone()[0]
    with as_role(db, "authenticated", E):
        db.execute("select claim_consultation(%s)", [cid])
        db.execute("select confirm_diagnosis(%s, %s, %s, %s)", [cid, outcome, pest, None if pest else "سبب آخر"])
    return cid


def _alerts(db, uid):
    with as_role(db, "authenticated", uid):
        return db.execute(
            "select pest_id, wilayat_id, consultation_id from user_notifications where kind = 'pest_nearby' and read_at is null"
        ).fetchall()


def test_map_counts_confirmed_cases_without_personal_data(db):
    _setup(db)
    _knowledge(db)
    _case(db, A, "nizwa", "dubas_bug")
    _case(db, B, "nizwa", "dubas_bug")
    _case(db, A, "bahla", "dubas_bug")
    _case(db, A, "nizwa", None, outcome="nutrient")  # not a pest
    _case(db, A, "nizwa", "fall_armyworm")  # Ministry's to announce
    with as_role(db, "anon", None):
        rows = db.execute("select * from pest_map(30)").fetchall()
    assert [(r[0], r[1], r[2], r[4]) for r in rows] == [("nizwa", "dubas_bug", "الدوباس", 2), ("bahla", "dubas_bug", "الدوباس", 1)]
    cols = [c.name for c in db.execute("select * from pest_map(30)").description]
    assert cols == ["wilayat_id", "pest_id", "pest_name_ar", "pest_name_en", "cases", "last_seen"]


def test_old_cases_drop_off_the_map(db):
    _setup(db)
    _knowledge(db)
    cid = _case(db, A, "nizwa", "dubas_bug")
    db.execute("update diagnosis_confirmations set confirmed_at = now() - interval '40 days' where consultation_id = %s", [cid])
    with as_role(db, "authenticated", B):
        assert db.execute("select * from pest_map(30)").fetchall() == []
        assert len(db.execute("select * from pest_map(90)").fetchall()) == 1


def test_farmers_in_the_wilayat_are_told_once_a_week(db):
    _setup(db)
    _knowledge(db)
    db.execute("insert into auth.users(id) values (%s)", [C])
    _farm(db, A, "nizwa")
    _farm(db, C, "nizwa")
    _farm(db, B, "bahla")
    _case(db, A, "nizwa", "dubas_bug")
    assert _alerts(db, C) == [("dubas_bug", "nizwa", None)]
    assert _alerts(db, A) == []  # asked it themself
    assert _alerts(db, B) == []  # another wilayat
    _case(db, B, "nizwa", "dubas_bug")
    assert len(_alerts(db, C)) == 1  # not again the same week
    _case(db, B, "nizwa", "fall_armyworm")
    assert len(_alerts(db, C)) == 1  # quarantine pest: no alert from the app
    with as_role(db, "authenticated", C):
        assert db.execute("select mark_pest_alerts_read()").fetchone()[0] == 1
    assert _alerts(db, C) == []


def test_consult_notifications_still_need_a_case(db):
    _setup(db)
    _knowledge(db)
    with pytest.raises(psycopg.errors.CheckViolation), db.transaction():
        db.execute("insert into user_notifications(user_id, kind, as_farmer) values (%s, 'consult_new', false)", [U])
    with pytest.raises(psycopg.errors.CheckViolation), db.transaction():
        db.execute("insert into user_notifications(user_id, kind, as_farmer) values (%s, 'pest_nearby', true)", [U])
