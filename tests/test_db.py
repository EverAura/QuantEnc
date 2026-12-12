import sqlite3
from pathlib import Path

import pytest
from PySide6.QtCore import QStandardPaths

from database.db import KeyRepository, get_db_path


def test_get_db_path_uses_appdata_and_creates_directory(monkeypatch, tmp_path: Path):
    fake_appdata = tmp_path / "custom_appdata"
    monkeypatch.setattr(
        QStandardPaths,
        "writableLocation",
        lambda _loc: str(fake_appdata),
    )

    db_path = get_db_path()
    assert db_path == fake_appdata / "QuantEnc.db"
    assert fake_appdata.is_dir()


def test_get_db_path_falls_back_when_standard_location_empty(
    monkeypatch, tmp_path: Path
):
    monkeypatch.setattr(QStandardPaths, "writableLocation", lambda _loc: "")
    import database.db as db_mod

    fake_module_file = tmp_path / "project" / "database" / "db.py"
    monkeypatch.setattr(db_mod, "__file__", str(fake_module_file))

    db_path = get_db_path()
    assert db_path == tmp_path / "project" / "data" / "QuantEnc.db"
    assert db_path.parent.is_dir()


def test_repository_initializes_schema_and_is_idempotent(tmp_path: Path):
    db_file = tmp_path / "test_quantenc.db"
    KeyRepository(db_path=db_file)
    # Re-opening an existing DB should succeed cleanly without resetting data
    repo = KeyRepository(db_path=db_file)

    assert db_file.is_file()
    assert repo.fetch_all() == []


def test_insert_and_fetch_all_preserves_order_and_types(tmp_path: Path):
    repo = KeyRepository(db_path=tmp_path / "keys.db")

    first = repo.insert(
        name="Primary Identity",
        key_type="X25519",
        public_key="age1primarykey0000000000000000000000000000000000000000000000",
        location="/keys/primary.key",
        is_recipient=False,
    )
    second = repo.insert(
        name="Alice Contact",
        key_type="PQ",
        public_key="age1pq1alicekey000000000000000000000000000000000000000000000",
        location="/keys/alice.pub",
        is_recipient=True,
    )

    assert first == {
        "id": 1,
        "name": "Primary Identity",
        "keyType": "X25519",
        "publicKey": "age1primarykey0000000000000000000000000000000000000000000000",
        "location": "/keys/primary.key",
        "isRecipient": False,
    }
    assert second["id"] == 2
    assert second["isRecipient"] is True

    rows = repo.fetch_all()
    assert len(rows) == 2
    assert [r["id"] for r in rows] == [1, 2]
    assert rows[0]["isRecipient"] is False
    assert rows[1]["isRecipient"] is True


def test_insert_duplicate_public_key_raises_integrity_error(tmp_path: Path):
    repo = KeyRepository(db_path=tmp_path / "unique.db")
    pub = "age1duplicatekey000000000000000000000000000000000000000000000"

    repo.insert("First", "X25519", pub, "/keys/first.key", is_recipient=False)

    with pytest.raises(sqlite3.IntegrityError):
        repo.insert("Second", "X25519", pub, "/keys/second.pub", is_recipient=True)

    assert len(repo.fetch_all()) == 1


def test_upgrade_to_identity_updates_record(tmp_path: Path):
    repo = KeyRepository(db_path=tmp_path / "upgrade.db")
    inserted = repo.insert(
        name="Bob (Public Only)",
        key_type="X25519",
        public_key="age1bobkey00000000000000000000000000000000000000000000000000",
        location="/keys/bob.pub",
        is_recipient=True,
    )
    other = repo.insert(
        name="Charlie",
        key_type="X25519",
        public_key="age1charliekey0000000000000000000000000000000000000000000000",
        location="/keys/charlie.pub",
        is_recipient=True,
    )

    repo.upgrade_to_identity(
        key_id=inserted["id"],
        new_name="Bob Full Identity",
        new_location="/keys/bob_secret.key",
    )

    rows = repo.fetch_all()
    assert rows[0] == {
        "id": inserted["id"],
        "name": "Bob Full Identity",
        "keyType": "X25519",
        "publicKey": "age1bobkey00000000000000000000000000000000000000000000000000",
        "location": "/keys/bob_secret.key",
        "isRecipient": False,
    }
    # Ensure unrelated row was not modified
    assert rows[1]["name"] == other["name"]
    assert rows[1]["isRecipient"] is True


def test_delete_removes_target_row_only(tmp_path: Path):
    repo = KeyRepository(db_path=tmp_path / "delete.db")
    k1 = repo.insert(
        "Key 1",
        "X25519",
        "age1keyone0000000000000000000000000000000000000000000000000",
        "/k1",
        False,
    )
    k2 = repo.insert(
        "Key 2",
        "PQ",
        "age1pq1keytwo0000000000000000000000000000000000000000000000",
        "/k2",
        True,
    )

    repo.delete(k1["id"])
    rows = repo.fetch_all()
    assert len(rows) == 1
    assert rows[0]["id"] == k2["id"]

    # Deleting a non-existent ID should be a clean no-op
    repo.delete(9999)
    assert len(repo.fetch_all()) == 1
