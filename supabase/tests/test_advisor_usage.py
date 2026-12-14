"""PLAN 3.3: the advisor's daily allowance, and the prompt kept in sync."""
import subprocess
import sys
import uuid
from pathlib import Path

import psycopg
import pytest
from supabase.tests.conftest import as_role

A, B = str(uuid.uuid4()), str(uuid.uuid4())
ROOT = Path(__file__).resolve().parents[2]


def _users(db):
    for uid in (A, B):
        db.execute("insert into auth.users(id) values (%s)", [uid])


def test_quota_counts_down_and_stops(db):
    _users(db)
    with as_role(db, "authenticated", A):
        left = [db.execute("select advisor_take_quota(3)").fetchone()[0] for _ in range(5)]
    assert left == [2, 1, 0, -1, -1]
    # Refused requests are not counted.
    assert db.execute("select requests from advisor_usage where user_id = %s", [A]).fetchone()[0] == 3
    # Each user has their own allowance.
    with as_role(db, "authenticated", B):
        assert db.execute("select advisor_take_quota(3)").fetchone()[0] == 2


def test_usage_private_and_read_only(db):
    _users(db)
    with as_role(db, "authenticated", A):
        db.execute("select advisor_take_quota(10)")
    with as_role(db, "authenticated", B):
        assert db.execute("select count(*) from advisor_usage").fetchone()[0] == 0
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("update advisor_usage set requests = 0")
    with as_role(db, "anon"):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select advisor_take_quota(10)")


def test_signed_out_and_bad_limit_refused(db):
    with as_role(db, "authenticated"):
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            db.execute("select advisor_take_quota(10)")
    _users(db)
    with as_role(db, "authenticated", A):
        with pytest.raises(psycopg.errors.InvalidParameterValue):
            db.execute("select advisor_take_quota(0)")


def test_prompt_json_matches_reviewed_doc():
    """The owner reviews the prompt in docs/design_3.3_advisor.md; the server
    must send exactly that text."""
    r = subprocess.run([sys.executable, str(ROOT / "tools" / "sync_advisor_prompt.py"), "--check"],
                       capture_output=True, text=True)
    assert r.returncode == 0, r.stdout
