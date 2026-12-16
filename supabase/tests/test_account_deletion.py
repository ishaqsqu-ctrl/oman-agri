"""4.4 In-app account deletion: removing an auth user must succeed for both
farmers and engineers, and take the farmer's own data with it."""
from supabase.tests.test_consultations import A, E, _setup
from supabase.tests.test_pest_map import _case, _farm, _knowledge


def test_deleting_a_farmer_removes_their_data(db):
    _setup(db)
    _knowledge(db)
    _farm(db, A, "nizwa")
    cid = _case(db, A, "nizwa", "dubas_bug")
    db.execute("delete from auth.users where id = %s", [A])
    assert db.execute("select count(*) from farms where owner_id = %s", [A]).fetchone()[0] == 0
    assert db.execute("select count(*) from consultations where id = %s", [cid]).fetchone()[0] == 0


def test_deleting_an_engineer_keeps_the_confirmation_anonymously(db):
    _setup(db)
    _knowledge(db)
    cid = _case(db, A, "nizwa", "dubas_bug")
    db.execute("delete from auth.users where id = %s", [E])
    row = db.execute(
        "select engineer_id, pest_id from diagnosis_confirmations where consultation_id = %s", [cid]
    ).fetchone()
    assert row == (None, "dubas_bug")
    assert db.execute("select engineer_id from consultations where id = %s", [cid]).fetchone()[0] is None
