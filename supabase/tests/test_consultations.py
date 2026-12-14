"""PLAN 3.4: consultations, engineers and diagnosis confirmations.

Farmers A and B, verified engineer E, unverified applicant U, admin.
A farmer sees only their own cases; an engineer sees the open queue and the
cases they claimed; state changes only through the functions.
"""
import uuid

import psycopg
import pytest
from supabase.tests.conftest import as_role

A, B, E, E2, U, ADMIN = (str(uuid.uuid4()) for _ in range(6))


def _setup(db):
    for uid in (A, B, E, E2, U, ADMIN):
        db.execute("insert into auth.users(id) values (%s)", [uid])
    db.execute("update profiles set role = 'admin' where id = %s", [ADMIN])
    for uid, name in ((E, "م. سالم"), (E2, "م. مريم"), (U, "متقدم")):
        with as_role(db, "authenticated", uid):
            db.execute("insert into engineer_profiles(id, full_name) values (%s, %s)", [uid, name])
    with as_role(db, "authenticated", ADMIN):
        db.execute("select verify_engineer(%s, true)", [E])
        db.execute("select verify_engineer(%s, true)", [E2])


def _ask(db, farmer=A, topic="diagnosis", consent=True):
    with as_role(db, "authenticated", farmer):
        return db.execute(
            "insert into consultations(topic, question, crop_id, training_consent, ai_route, ai_reasons) "
            "values (%s, 'أوراق النخلة صفراء وعليها مادة لزجة', 'date_palm', %s, 'referEngineer', '{lowConfidence}') "
            "returning id",
            [topic, consent],
        ).fetchone()[0]


def _visible(db, uid):
    with as_role(db, "authenticated", uid):
        return {r[0] for r in db.execute("select id from consultations").fetchall()}


def test_verification_is_admin_only(db):
    _setup(db)
    with as_role(db, "authenticated", U):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("update engineer_profiles set verified = true where id = %s", [U])
    with as_role(db, "authenticated", U):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select verify_engineer(%s, true)", [U])
    # Insert cannot sneak in verified = true either.
    X = str(uuid.uuid4())
    db.execute("insert into auth.users(id) values (%s)", [X])
    with as_role(db, "authenticated", X):
        db.execute("insert into engineer_profiles(id, full_name, verified) values (%s, 'x y', true)", [X])
    assert db.execute("select verified from engineer_profiles where id = %s", [X]).fetchone()[0] is False
    assert db.execute("select role::text from profiles where id = %s", [E]).fetchone()[0] == "engineer"
    with as_role(db, "authenticated", E):
        assert db.execute("select is_engineer()").fetchone()[0] is True
    with as_role(db, "authenticated", U):
        assert db.execute("select is_engineer()").fetchone()[0] is False


def test_farmer_sees_only_own_cases(db):
    _setup(db)
    a = _ask(db, A)
    b = _ask(db, B)
    assert _visible(db, A) == {a}
    assert _visible(db, B) == {b}
    # The unverified applicant sees nothing; a verified engineer sees the open queue.
    assert _visible(db, U) == set()
    assert _visible(db, E) == {a, b}
    assert _visible(db, ADMIN) == {a, b}
    with as_role(db, "anon"):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select id from consultations")


def test_cannot_open_case_for_someone_else_or_preassigned(db):
    _setup(db)
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into consultations(farmer_id, topic, question) values (%s, 'other', 'سؤال')", [B])
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute(
                "insert into consultations(topic, question, status, engineer_id) values ('other', 'سؤال', 'claimed', %s)",
                [E],
            )


def test_no_direct_updates(db):
    _setup(db)
    a = _ask(db, A)
    with as_role(db, "authenticated", A):
        n = db.execute("update consultations set status = 'closed' where id = %s", [a]).rowcount
    assert n == 0
    with as_role(db, "authenticated", E):
        n = db.execute("update consultations set engineer_id = %s where id = %s", [E, a]).rowcount
    assert n == 0


def test_claim_flow_and_thread(db):
    _setup(db)
    a = _ask(db, A)
    with as_role(db, "authenticated", U):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select claim_consultation(%s)", [a])
    with as_role(db, "authenticated", E):
        db.execute("select claim_consultation(%s)", [a])
    # Taken: the second engineer can neither claim nor see it any more.
    with as_role(db, "authenticated", E2):
        with pytest.raises(psycopg.errors.NoDataFound):
            db.execute("select claim_consultation(%s)", [a])
    assert a not in _visible(db, E2)

    # Farmer B and engineer E2 cannot write in the thread.
    for outsider in (B, E2):
        with as_role(db, "authenticated", outsider):
            with pytest.raises(psycopg.errors.InsufficientPrivilege):
                db.execute("insert into consultation_messages(consultation_id, body) values (%s, 'مرحبا')", [a])

    with as_role(db, "authenticated", E):
        db.execute("insert into consultation_messages(consultation_id, body) values (%s, 'هذه حشرة الدوباس')", [a])
    status = db.execute("select status::text, answered_at is not null from consultations where id = %s", [a]).fetchone()
    assert status == ("answered", True)
    with as_role(db, "authenticated", A):
        db.execute("insert into consultation_messages(consultation_id, body) values (%s, 'ماذا أفعل؟')", [a])
        msgs = db.execute("select count(*) from consultation_messages where consultation_id = %s", [a]).fetchone()[0]
    assert msgs == 2
    assert db.execute("select status::text from consultations where id = %s", [a]).fetchone()[0] == "claimed"
    with as_role(db, "authenticated", B):
        assert db.execute("select count(*) from consultation_messages").fetchone()[0] == 0

    # Once answered, the engineer cannot hand it back silently.
    with as_role(db, "authenticated", E):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select release_consultation(%s)", [a])

    # Close with a rating; then nobody can write.
    with as_role(db, "authenticated", B):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select close_consultation(%s, 5::smallint)", [a])
    with as_role(db, "authenticated", A):
        db.execute("select close_consultation(%s, 5::smallint)", [a])
    assert db.execute("select status::text, farmer_rating from consultations where id = %s", [a]).fetchone() == (
        "closed", 5)
    with as_role(db, "authenticated", E):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into consultation_messages(consultation_id, body) values (%s, 'متابعة')", [a])


def test_release_before_answering(db):
    _setup(db)
    a = _ask(db, A)
    with as_role(db, "authenticated", E):
        db.execute("select claim_consultation(%s)", [a])
        db.execute("select release_consultation(%s)", [a])
    row = db.execute("select status::text, engineer_id from consultations where id = %s", [a]).fetchone()
    assert row == ("open", None)


def test_photos_only_in_own_case_folder(db):
    _setup(db)
    a = _ask(db, A)
    with as_role(db, "authenticated", A):
        db.execute("select set_consultation_photos(%s, %s)", [a, [f"{A}/{a}/1.jpg", f"{A}/{a}/2.jpg"]])
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select set_consultation_photos(%s, %s)", [a, [f"{B}/{a}/1.jpg"]])
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InvalidParameterValue):
            db.execute("select set_consultation_photos(%s, %s)", [a, [f"{A}/{a}/{i}.jpg" for i in range(4)]])
    with as_role(db, "authenticated", B):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select set_consultation_photos(%s, %s)", [a, [f"{B}/{a}/1.jpg"]])


def test_confirm_diagnosis_and_eval_set(db):
    _setup(db)
    a = _ask(db, A, consent=True)
    b = _ask(db, B, consent=False)
    irrigation = _ask(db, A, topic="irrigation")
    with as_role(db, "authenticated", E):
        for c in (a, b, irrigation):
            db.execute("select claim_consultation(%s)", [c])
    # Not the engineer of the case.
    with as_role(db, "authenticated", E2):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select confirm_diagnosis(%s, 'confirmed_pest', 'dubas_bug')", [a])
    with as_role(db, "authenticated", E):
        db.execute("select confirm_diagnosis(%s, 'confirmed_pest', 'dubas_bug')", [a])
        db.execute("select confirm_diagnosis(%s, 'nutrient', null, 'نقص البوتاسيوم')", [b])
    with as_role(db, "authenticated", E):
        with pytest.raises(psycopg.errors.InvalidParameterValue):
            db.execute("select confirm_diagnosis(%s, 'nutrient')", [irrigation])
    with as_role(db, "authenticated", E):
        # A confirmed pest must name it.
        with pytest.raises(psycopg.errors.CheckViolation):
            db.execute("select confirm_diagnosis(%s, 'confirmed_pest')", [b])
    with as_role(db, "authenticated", A):
        assert db.execute("select pest_id from diagnosis_confirmations").fetchall() == [("dubas_bug",)]
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select * from diagnosis_eval_set()")
    with as_role(db, "authenticated", ADMIN):
        rows = db.execute("select consultation_id, pest_id from diagnosis_eval_set()").fetchall()
    # Only the case whose farmer consented.
    assert [(str(r[0]), r[1]) for r in rows] == [(str(a), "dubas_bug")]


def test_anon_cannot_call_functions(db):
    _setup(db)
    a = _ask(db, A)
    with as_role(db, "anon"):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select claim_consultation(%s)", [a])
