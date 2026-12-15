"""Notify engineers of new consultations and each side of replies.

Rows are written only by triggers; each person reads and marks only their own.
"""
import psycopg
import pytest
from supabase.tests.conftest import as_role
from supabase.tests.test_consultations import A, B, E, E2, U, _ask, _setup


def _mine(db, uid, unread=True):
    with as_role(db, "authenticated", uid):
        q = "select kind, consultation_id from user_notifications"
        if unread:
            q += " where read_at is null"
        return sorted((k, str(c)) for k, c in db.execute(q).fetchall())


def test_new_case_tells_verified_engineers_only(db):
    _setup(db)
    a = str(_ask(db))
    assert _mine(db, E) == [("consult_new", a)]
    assert _mine(db, E2) == [("consult_new", a)]
    assert _mine(db, U) == []  # applicant, not verified
    assert _mine(db, A) == []
    assert _mine(db, B) == []


def test_claim_tells_farmer_and_clears_queue_items(db):
    _setup(db)
    a = str(_ask(db))
    with as_role(db, "authenticated", E):
        db.execute("select claim_consultation(%s)", [a])
    assert _mine(db, A) == [("consult_claimed", a)]
    assert _mine(db, E2) == []  # gone from the queue
    assert _mine(db, E) == []


def test_messages_tell_the_other_side(db):
    _setup(db)
    a = str(_ask(db))
    with as_role(db, "authenticated", E):
        db.execute("select claim_consultation(%s)", [a])
        db.execute("insert into consultation_messages(consultation_id, body) values (%s, 'هذه حشرة الدوباس')", [a])
    assert ("consult_reply", a) in _mine(db, A)
    with as_role(db, "authenticated", A):
        assert {r[0] for r in db.execute("select as_farmer from user_notifications").fetchall()} == {True}
    with as_role(db, "authenticated", E2):
        assert {r[0] for r in db.execute("select as_farmer from user_notifications").fetchall()} == {False}
    with as_role(db, "authenticated", A):
        assert db.execute("select mark_notifications_read(%s)", [a]).fetchone()[0] == 2
        db.execute("insert into consultation_messages(consultation_id, body) values (%s, 'ماذا أفعل؟')", [a])
    assert _mine(db, A) == []
    assert _mine(db, E) == [("consult_reply", a)]
    assert _mine(db, E2) == []


def test_release_tells_the_other_engineers_again(db):
    _setup(db)
    a = str(_ask(db))
    with as_role(db, "authenticated", E):
        db.execute("select claim_consultation(%s)", [a])
        db.execute("select release_consultation(%s)", [a])
    assert _mine(db, E2) == [("consult_new", a)]
    assert _mine(db, E) == []


def test_no_writes_from_the_app(db):
    _setup(db)
    a = str(_ask(db))
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute(
                "insert into user_notifications(user_id, kind, consultation_id, topic, as_farmer) values (%s, 'consult_new', %s, 'other', false)",
                [A, a],
            )
    with as_role(db, "authenticated", E):
        # RLS hides other people's rows: the update touches nothing.
        n = db.execute("update user_notifications set read_at = now() where user_id = %s", [E2]).rowcount
        assert n == 0
        # Marking only touches your own.
        db.execute("select mark_notifications_read()")
    assert _mine(db, E2) == [("consult_new", a)]
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select notify_consultation_new()")


def test_device_tokens_are_private(db):
    _setup(db)
    with as_role(db, "authenticated", A):
        db.execute("insert into device_tokens(token, platform) values ('tok-aaaaaaaaaaaa', 'fcm')")
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("insert into device_tokens(token, platform, user_id) values ('tok-bbbbbbbbbbbb', 'hms', %s)", [B])
    with as_role(db, "authenticated", B):
        assert db.execute("select count(*) from device_tokens").fetchone()[0] == 0
