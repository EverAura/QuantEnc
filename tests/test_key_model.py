import os
import shutil
import sys
from pathlib import Path

import pytest
from PySide6.QtCore import QByteArray, QModelIndex, QUrl
from PySide6.QtGui import QGuiApplication

import models.key_model as key_model_mod
from database.db import KeyRepository
from models.key_model import KeyListModel, normalize_public_key
from services.age_service import AgeService


@pytest.fixture
def isolated_env(monkeypatch, tmp_path: Path):
    """
    Ensure all tests use temporary SQLite databases and files in tmp_path,
    and resolve `age` / `age-keygen` exclusively from QuantEnc/bin while
    keeping system PATH available for `ssh-keygen`.
    """
    project_root = Path(__file__).resolve().parent.parent
    real_bin_dir = project_root / "bin"
    exe_suffix = ".exe" if sys.platform == "win32" else ""
    assert (real_bin_dir / f"age{exe_suffix}").is_file()
    assert (real_bin_dir / f"age-keygen{exe_suffix}").is_file()

    # Strip any external `age` directories from PATH so only QuantEnc/bin is used
    raw_path = os.environ.get("PATH", "")
    filtered_entries = []
    for entry in raw_path.split(os.pathsep):
        if not entry:
            continue
        p = Path(entry)
        if p.resolve() == real_bin_dir.resolve():
            continue
        if (p / f"age{exe_suffix}").is_file() or (
            p / f"age-keygen{exe_suffix}"
        ).is_file():
            continue
        filtered_entries.append(entry)
    monkeypatch.setenv("PATH", os.pathsep.join(filtered_entries))

    # Point KeyRepository() default initialization to an isolated temp SQLite DB
    db_file = tmp_path / "test_keys.db"
    monkeypatch.setattr(
        key_model_mod,
        "KeyRepository",
        lambda db_path=None: KeyRepository(db_path or db_file),
    )

    return {
        "db_file": db_file,
        "bin_dir": real_bin_dir,
        "tmp_path": tmp_path,
    }


@pytest.fixture
def model(qtbot, isolated_env) -> KeyListModel:
    m = KeyListModel()
    assert m._age.bin_dir.resolve() == isolated_env["bin_dir"].resolve()
    return m


# -----------------------------------------------------------------------------
# Pure Helpers & QAbstractListModel Interface
# -----------------------------------------------------------------------------


def test_normalize_public_key():
    age_key = "  age1ql3z7hjy54pw3hyww5ayyfg7zqgvc7w3j2elw8zmrj2kg5sfn9aqmcac8p  "
    assert normalize_public_key(age_key) == age_key.strip()

    ssh_with_comment = "  ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl user@host  "
    assert (
        normalize_public_key(ssh_with_comment)
        == "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl"
    )


def test_roles_and_out_of_bounds_data(model: KeyListModel):
    roles = model.roleNames()
    assert roles[KeyListModel.NameRole] == QByteArray(b"name")
    assert roles[KeyListModel.KeyTypeRole] == QByteArray(b"keyType")
    assert roles[KeyListModel.PublicKeyRole] == QByteArray(b"publicKey")
    assert roles[KeyListModel.LocationRole] == QByteArray(b"location")
    assert roles[KeyListModel.IsAvailableRole] == QByteArray(b"isAvailable")
    assert roles[KeyListModel.IsRecipientRole] == QByteArray(b"isRecipient")
    assert roles[KeyListModel.IsPQRole] == QByteArray(b"isPQ")

    assert model.count == 0
    assert model.rowCount(QModelIndex()) == 0
    assert model.data(QModelIndex(), KeyListModel.NameRole) is None
    assert model.data(model.index(0, 0), KeyListModel.NameRole) is None


# -----------------------------------------------------------------------------
# Key Generation (X25519 & PQ)
# -----------------------------------------------------------------------------


def test_create_key_persists_to_db_and_model(
    qtbot,
    model: KeyListModel,
    tmp_path: Path,
):
    keys_dir = tmp_path / "generated_keys"

    with qtbot.waitSignal(model.countChanged, timeout=10000):
        model.createKey("Work Laptop", str(keys_dir))

    assert model.count == 1
    idx = model.index(0, 0)
    assert model.data(idx, KeyListModel.NameRole) == "Work Laptop"
    assert model.data(idx, KeyListModel.KeyTypeRole) == "PQ"
    assert model.data(idx, KeyListModel.IsPQRole) is True
    pub_key = model.data(idx, KeyListModel.PublicKeyRole)
    assert pub_key.startswith("age1pq1")
    saved_path = Path(model.data(idx, KeyListModel.LocationRole))
    assert saved_path == keys_dir / "work_laptop.key"
    assert saved_path.is_file()
    assert model.data(idx, KeyListModel.IsAvailableRole) is True
    assert model.data(idx, KeyListModel.IsRecipientRole) is False

    # Verify reload from the isolated SQLite database
    reloaded = KeyListModel()
    assert reloaded.count == 1
    assert reloaded.data(reloaded.index(0, 0), KeyListModel.PublicKeyRole) == pub_key


# -----------------------------------------------------------------------------
# Key Import, Recipient -> Full Identity Upgrade & Deduplication
# -----------------------------------------------------------------------------


def test_import_recipient_then_upgrade_to_full_identity(
    qtbot, model: KeyListModel, tmp_path: Path
):
    # Generate a real keypair in a staging subfolder using a standalone AgeService
    helper_age = AgeService()
    staging = tmp_path / "staging"
    full_key_file = staging / "alice.key"
    with qtbot.waitSignal(helper_age.keyGenerated, timeout=10000) as gen_blocker:
        helper_age.generate_key_async("Alice", "PQ", full_key_file)
    _, _, pub_key, _, _ = gen_blocker.args
    assert pub_key.startswith("age1pq1"), f"Unexpected pub_key from keygen: {pub_key!r}"

    # Create a public-only .pub file
    pub_file = staging / "alice.pub"
    pub_file.write_text(f"{pub_key}\n", encoding="utf-8")

    notices = []
    upgraded = []
    model.keyNotice.connect(lambda t, m, err: notices.append((t, m, err)))
    model.keyUpgraded.connect(lambda: upgraded.append(True))

    # 1. Import the .pub file -> stored as recipient-only
    model.importKey("Alice Contact", str(pub_file))
    qtbot.waitUntil(lambda: model.count == 1 or len(notices) > 0, timeout=10000)
    assert model.count == 1, f"Import failed with notices={notices}"

    idx = model.index(0, 0)
    assert model.data(idx, KeyListModel.IsRecipientRole) is True
    assert model.data(idx, KeyListModel.LocationRole) == str(pub_file)

    # 2. Import the matching private key -> upgrades existing row in-place
    model.importKey("Alice Full", str(full_key_file))
    qtbot.waitUntil(lambda: len(notices) > 0, timeout=10000)

    title, msg, is_error = notices[0]
    assert is_error is False, f"Unexpected keyNotice error: {title} -> {msg}"
    assert "Upgraded" in title
    assert len(upgraded) == 1
    assert model.count == 1
    assert model.data(idx, KeyListModel.NameRole) == "Alice Full"
    assert model.data(idx, KeyListModel.LocationRole) == str(full_key_file)
    assert model.data(idx, KeyListModel.IsRecipientRole) is False
    assert model.data(idx, KeyListModel.IsAvailableRole) is True


def test_duplicate_key_blocked(qtbot, model: KeyListModel, tmp_path: Path):
    keys_dir = tmp_path / "keys"
    with qtbot.waitSignal(model.countChanged, timeout=10000):
        model.createKey("Primary", str(keys_dir))

    original_path = Path(model.data(model.index(0, 0), KeyListModel.LocationRole))
    copied_path = tmp_path / "copied_primary.key"
    shutil.copy2(original_path, copied_path)

    with qtbot.waitSignal(model.keyNotice, timeout=10000) as blocker:
        model.importKey("Duplicate Attempt", str(copied_path))

    title, _msg, is_error = blocker.args
    assert is_error is True
    assert "Duplicate" in title
    assert model.count == 1


@pytest.mark.skipif(shutil.which("ssh-keygen") is None, reason="ssh-keygen not in PATH")
def test_ssh_key_import_and_comment_normalized_deduplication(
    qtbot, model: KeyListModel, tmp_path: Path
):
    import subprocess

    ssh_priv = tmp_path / "id_ed25519"
    subprocess.run(
        [
            "ssh-keygen",
            "-t",
            "ed25519",
            "-N",
            "",
            "-C",
            "first@laptop",
            "-f",
            str(ssh_priv),
        ],
        check=True,
        capture_output=True,
    )

    with qtbot.waitSignal(model.countChanged, timeout=10000):
        model.importKey("SSH Identity", str(ssh_priv))

    assert model.count == 1
    idx = model.index(0, 0)
    assert model.data(idx, KeyListModel.KeyTypeRole) == "SSH-Ed25519"
    assert model.data(idx, KeyListModel.IsPQRole) is False
    assert model.data(idx, KeyListModel.IsRecipientRole) is False

    # Importing a duplicate SSH private key copy (with a different comment in sibling .pub) must be blocked as duplicate
    ssh_priv_copy = tmp_path / "id_ed25519_copy"
    shutil.copy2(ssh_priv, ssh_priv_copy)
    raw_pub = (tmp_path / "id_ed25519.pub").read_text(encoding="utf-8").strip()
    parts = raw_pub.split()
    (tmp_path / "id_ed25519_copy.pub").write_text(
        f"{parts[0]} {parts[1]} second@desktop\n", encoding="utf-8"
    )

    with qtbot.waitSignal(model.keyNotice, timeout=10000) as blocker:
        model.importKey("SSH Duplicate", str(ssh_priv_copy))

    assert blocker.args[2] is True
    assert "Duplicate" in blocker.args[0]
    assert model.count == 1


# -----------------------------------------------------------------------------
# Availability Refresh & Removal
# -----------------------------------------------------------------------------


def test_refresh_availability_and_remove_key(
    qtbot, model: KeyListModel, tmp_path: Path
):
    keys_dir = tmp_path / "keys"
    with qtbot.waitSignal(model.countChanged, timeout=10000):
        model.createKey("TempKey", str(keys_dir))

    key_file = Path(model.data(model.index(0, 0), KeyListModel.LocationRole))
    assert model.data(model.index(0, 0), KeyListModel.IsAvailableRole) is True

    # Delete file on disk and refresh availability
    key_file.unlink()
    with qtbot.waitSignal(model.dataChanged, timeout=5000):
        model.refreshAvailability()
    assert model.data(model.index(0, 0), KeyListModel.IsAvailableRole) is False

    # Re-create dummy file to verify removeKey(..., delete_file=True) removes both DB row & file
    key_file.write_text("dummy", encoding="utf-8")
    with qtbot.waitSignal(model.countChanged, timeout=5000):
        model.removeKey(0, delete_file=True)

    assert model.count == 0
    assert not key_file.exists()


# -----------------------------------------------------------------------------
# Sharing Helpers (Clipboard, QR Data URI, Export .pub)
# -----------------------------------------------------------------------------


def test_sharing_helpers(qtbot, model: KeyListModel, tmp_path: Path):
    sample_pub = "age1ql3z7hjy54pw3hyww5ayyfg7zqgvc7w3j2elw8zmrj2kg5sfn9aqmcac8p"

    # Clipboard copy
    model.copyPublicKey(sample_pub)
    clipboard = QGuiApplication.clipboard()
    if clipboard is not None:
        assert clipboard.text() == sample_pub

    # QR SVG data URI
    assert model.generateQrDataUri("") == ""
    qr_uri = model.generateQrDataUri(sample_pub)
    assert qr_uri.startswith("data:image/svg+xml;utf8,<svg")

    # Default export URL
    default_url = model.getDefaultExportUrl(str(tmp_path / "my_key.key"), "My Key")
    assert Path(default_url.toLocalFile()) == tmp_path / "my_key.pub"

    notices = []
    model.keyNotice.connect(lambda *args: notices.append(args))

    # Export .pub file (success -> True, no modal)
    export_dest = tmp_path / "exported" / "shared.pub"
    exported = model.exportPublicKeyFile(
        sample_pub, "My Key", QUrl.fromLocalFile(str(export_dest))
    )

    assert exported is True
    assert notices == []
    exported_text = export_dest.read_text(encoding="utf-8")
    assert "# QuantEnc public recipient: My Key" in exported_text
    assert sample_pub in exported_text

    # Export .pub file (non-local URL returns False without notice)
    assert (
        model.exportPublicKeyFile(sample_pub, "My Key", QUrl("https://example.com"))
        is False
    )
    assert notices == []

    # Export .pub file (destination blocked by an existing file -> False + error notice)
    blocked_parent = tmp_path / "not_a_dir"
    blocked_parent.write_text("file", encoding="utf-8")
    with qtbot.waitSignal(model.keyNotice, timeout=5000) as err_blocker:
        failed = model.exportPublicKeyFile(
            sample_pub, "My Key", QUrl.fromLocalFile(str(blocked_parent / "shared.pub"))
        )

    assert failed is False
    assert err_blocker.args[2] is True
