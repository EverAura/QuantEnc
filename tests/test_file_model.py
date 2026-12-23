import os
import sys
from pathlib import Path

import pytest
from PySide6.QtCore import QByteArray, QModelIndex, QUrl

import models.file_model as file_model_mod
from database.db import KeyRepository
from models.file_model import FileListModel


def _strip_external_age_from_path(
    monkeypatch: pytest.MonkeyPatch, project_bin: Path
) -> None:
    """Ensure external `age` binaries on PATH cannot shadow QuantEnc/bin."""
    exe_names = ("age.exe", "age") if sys.platform == "win32" else ("age",)
    clean_entries: list[str] = []
    for entry in os.environ.get("PATH", "").split(os.pathsep):
        if not entry:
            continue
        p = Path(entry)
        try:
            if p.resolve() == project_bin.resolve():
                clean_entries.append(entry)
                continue
        except OSError:
            pass
        if any((p / exe).is_file() for exe in exe_names):
            continue
        clean_entries.append(entry)
    monkeypatch.setenv("PATH", os.pathsep.join(clean_entries))


@pytest.fixture
def project_bin(monkeypatch: pytest.MonkeyPatch) -> Path:
    root = Path(__file__).resolve().parent.parent
    bin_dir = root / "bin"
    _strip_external_age_from_path(monkeypatch, bin_dir)
    for tool in ("age", "age-keygen", "age-inspect", "age-plugin-batchpass"):
        exe = f"{tool}.exe" if sys.platform == "win32" else tool
        assert (bin_dir / exe).is_file(), f"Missing real binary in bin/: {exe}"
    return bin_dir


@pytest.fixture
def isolated_repo(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> KeyRepository:
    """Provide an isolated SQLite KeyRepository in tmp_path and patch FileListModel."""
    db_file = tmp_path / "quantenc_test.db"
    repo = KeyRepository(db_path=db_file)
    monkeypatch.setattr(file_model_mod, "KeyRepository", lambda: repo)
    return repo


@pytest.fixture
def model(qtbot, project_bin: Path, isolated_repo: KeyRepository) -> FileListModel:
    m = FileListModel()
    assert m._age.bin_dir.resolve() == project_bin.resolve()
    return m


# ---------------------------------------------------------------------------
# 1. Ingestion, Roles, Deduplication & View State
# ---------------------------------------------------------------------------


def test_role_names_and_empty_bounds(model: FileListModel):
    roles = model.roleNames()
    assert roles == {
        FileListModel.NameRole: QByteArray(b"name"),
        FileListModel.FullPathRole: QByteArray(b"fullPath"),
        FileListModel.CategoryRole: QByteArray(b"category"),
        FileListModel.StatusRole: QByteArray(b"status"),
        FileListModel.StatusMessageRole: QByteArray(b"statusMessage"),
        FileListModel.ProgressRole: QByteArray(b"progress"),
        FileListModel.SectionRole: QByteArray(b"section"),
        FileListModel.EncryptionKindRole: QByteArray(b"encryptionKind"),
    }
    assert model.rowCount() == 0
    assert model.count == 0
    assert model.data(QModelIndex(), FileListModel.NameRole) is None
    assert model.data(model.index(0, 0), FileListModel.NameRole) is None


def test_add_urls_deduplicates_and_rejects_folders(
    qtbot, model: FileListModel, tmp_path: Path
):
    f1 = tmp_path / "alpha.txt"
    f2 = tmp_path / "beta.pdf"
    folder_a = tmp_path / "subdir_a"
    folder_b = tmp_path / "subdir_b"
    f1.write_text("alpha", encoding="utf-8")
    f2.write_bytes(b"%PDF-1.4")
    folder_a.mkdir()
    folder_b.mkdir()

    with qtbot.waitSignal(model.fileNotice, timeout=3000) as notice_blocker:
        model.addUrls(
            [
                QUrl.fromLocalFile(str(f1)),
                str(f1),  # duplicate path string
                QUrl.fromLocalFile(str(f2)),
                QUrl.fromLocalFile(str(folder_a)),
                str(folder_b),
            ]
        )

    title, msg, is_error = notice_blocker.args
    assert title == "Folders Not Supported"
    assert is_error is True
    assert "subdir_a" in msg and "subdir_b" in msg

    assert model.count == 2
    qtbot.waitUntil(
        lambda: (
            model.data(model.index(0, 0), FileListModel.StatusRole) == "ready"
            and model.data(model.index(1, 0), FileListModel.StatusRole) == "ready"
        ),
        timeout=5000,
    )
    assert model.data(model.index(0, 0), FileListModel.NameRole) == "alpha.txt"
    assert model.data(model.index(0, 0), FileListModel.CategoryRole) == "unencrypted"
    assert model.data(model.index(0, 0), FileListModel.SectionRole) == "unencrypted"
    assert model.data(model.index(0, 0), FileListModel.ProgressRole) == 0.0
    assert model.data(model.index(1, 0), FileListModel.NameRole) == "beta.pdf"
    assert model.unencryptedSectionCount == 2
    assert model.encryptedSectionCount == 0


def test_remove_clear_and_return_to_selection(model: FileListModel, tmp_path: Path):
    f1 = tmp_path / "one.txt"
    f2 = tmp_path / "two.txt"
    f1.write_text("1", encoding="utf-8")
    f2.write_text("2", encoding="utf-8")

    model.addUrls([str(f1), str(f2)])
    assert model.count == 2

    model.remove(0)
    assert model.count == 1
    assert model.data(model.index(0, 0), FileListModel.NameRole) == "two.txt"

    model.removeByPath(str(f2))
    assert model.count == 0
    model.addUrls([str(f2)])
    assert model.count == 1

    model._in_process_view = True
    model.returnToSelection()
    assert model.inProcessView is False

    model._in_process_view = True
    model.clear()
    assert model.count == 0
    assert model.inProcessView is False


# ---------------------------------------------------------------------------
# 2. Real File Inspection via `age-inspect`
# ---------------------------------------------------------------------------


def test_inspect_all_classifies_plain_passphrase_and_key_files(
    qtbot, model: FileListModel, tmp_path: Path
):
    plain_file = tmp_path / "plain.txt"
    plain_file.write_text("unencrypted text", encoding="utf-8")

    pass_src = tmp_path / "pass_src.txt"
    pass_src.write_text("secret passphrase text", encoding="utf-8")
    with qtbot.waitSignal(model._age.encryptFinished, timeout=10000) as pass_enc:
        model._age.encrypt_single_async(
            "prep-pass", pass_src, mode="password", passphrase="correct-horse-battery"
        )
    assert pass_enc.args[1] is True
    pass_age = Path(pass_enc.args[2])

    key_file = tmp_path / "id_pq.key"
    with qtbot.waitSignal(model._age.keyGenerated, timeout=5000) as gen_blk:
        model._age.generate_key_async("TestKey", "PQ", key_file)
    pub_key = gen_blk.args[2]

    key_src = tmp_path / "key_src.txt"
    key_src.write_text("secret key text", encoding="utf-8")
    with qtbot.waitSignal(model._age.encryptFinished, timeout=10000) as key_enc:
        model._age.encrypt_single_async(
            "prep-key", key_src, mode="key", recipient_strings=[pub_key]
        )
    assert key_enc.args[1] is True
    key_age = Path(key_enc.args[2])

    model.addUrls([str(plain_file), str(pass_age), str(key_age)])
    assert model.count == 3
    qtbot.waitUntil(
        lambda: all(
            model.data(model.index(r, 0), FileListModel.StatusRole) == "ready"
            for r in range(model.count)
        ),
        timeout=10000,
    )

    with qtbot.waitSignal(model.inspectionCompleted, timeout=10000):
        model.inspectAll()

    assert model.inProcessView is True
    assert model.isInspecting is False
    assert model.unencryptedCount == 1
    assert model.encryptedCount == 2
    assert model.unencryptedSectionCount == 1
    assert model.encryptedSectionCount == 2

    summary = {
        model.data(model.index(r, 0), FileListModel.NameRole): (
            model.data(model.index(r, 0), FileListModel.CategoryRole),
            model.data(model.index(r, 0), FileListModel.SectionRole),
            model.data(model.index(r, 0), FileListModel.EncryptionKindRole),
        )
        for r in range(model.count)
    }
    assert summary == {
        "plain.txt": ("unencrypted", "unencrypted", ""),
        pass_age.name: ("encrypted_password", "encrypted", "passphrase"),
        key_age.name: ("encrypted_key", "encrypted", "pq"),
    }


# ---------------------------------------------------------------------------
# 3. Sequential & Batch (.tar.age) Encryption
# ---------------------------------------------------------------------------


def test_encrypt_unencrypted_validation_notices(
    qtbot, model: FileListModel, tmp_path: Path
):
    f1 = tmp_path / "doc.txt"
    f1.write_text("hello", encoding="utf-8")
    model.addUrls([str(f1)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    with qtbot.waitSignal(model.fileNotice, timeout=3000) as n1:
        model.encryptUnencrypted(False, "key", [], "", "")
    assert n1.args[0] == "Key Required"
    assert n1.args[2] is True

    with qtbot.waitSignal(model.fileNotice, timeout=3000) as n2:
        model.encryptUnencrypted(False, "passphrase", [], "", "")
    assert n2.args[0] == "Passphrase Required"
    assert n2.args[2] is True


def test_encrypt_unencrypted_sequential_and_batch_tar(
    qtbot, model: FileListModel, tmp_path: Path
):
    key1_file = tmp_path / "recipient_1.key"
    key2_file = tmp_path / "recipient_2.key"
    with qtbot.waitSignal(model._age.keyGenerated, timeout=5000) as gen1:
        model._age.generate_key_async("Recipient1", "PQ", key1_file)
    with qtbot.waitSignal(model._age.keyGenerated, timeout=5000) as gen2:
        model._age.generate_key_async("Recipient2", "PQ", key2_file)
    pub1 = gen1.args[2]
    pub2 = gen2.args[2]

    # Part A: Sequential multi-recipient PQ encryption of 2 files
    f1 = tmp_path / "item1.txt"
    f2 = tmp_path / "item2.txt"
    f1.write_text("payload 1", encoding="utf-8")
    f2.write_text("payload 2", encoding="utf-8")

    model.addUrls([str(f1), str(f2)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    model.encryptUnencrypted(
        as_tar=False,
        method="key",
        stored_public_keys=[pub1, pub2],
        passphrase="",
    )
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=15000)

    out1 = tmp_path / "item1.txt.age"
    out2 = tmp_path / "item2.txt.age"
    assert out1.is_file()
    assert out2.is_file()
    assert model.count == 2
    assert model.unencryptedSectionCount == 2  # stays in unencrypted section after done
    assert model.unencryptedCount == 0
    assert model.data(model.index(0, 0), FileListModel.NameRole) == "item1.txt.age"
    assert model.data(model.index(0, 0), FileListModel.FullPathRole) == str(out1)
    assert model.data(model.index(1, 0), FileListModel.NameRole) == "item2.txt.age"
    for r in range(model.count):
        assert model.data(model.index(r, 0), FileListModel.StatusRole) == "done"
        assert model.data(model.index(r, 0), FileListModel.ProgressRole) == 1.0

    # Part B: Batch .tar.age encryption collapses source rows into 1 output row
    model.clear()
    b1 = tmp_path / "b1.txt"
    b2 = tmp_path / "b2.txt"
    b1.write_text("batch A", encoding="utf-8")
    b2.write_text("batch B", encoding="utf-8")

    model.addUrls([str(b1), str(b2)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    model.encryptUnencrypted(
        as_tar=True,
        method="passphrase",
        stored_public_keys=[],
        passphrase="batch-secret-password",
        archive_name="my_bundle",
    )
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=15000)

    bundle_path = tmp_path / "my_bundle.tar.age"
    assert bundle_path.is_file()
    assert model.count == 1
    assert model.unencryptedSectionCount == 1
    assert model.data(model.index(0, 0), FileListModel.NameRole) == "my_bundle.tar.age"
    assert model.data(model.index(0, 0), FileListModel.FullPathRole) == str(bundle_path)
    assert model.data(model.index(0, 0), FileListModel.StatusRole) == "done"
    assert model.data(model.index(0, 0), FileListModel.ProgressRole) == 1.0


# ---------------------------------------------------------------------------
# 4. Single-File Decryption (Passphrase, All Stored Keys, URL Keyfile)
# ---------------------------------------------------------------------------


def test_decrypt_with_password_success_and_wrong_password(
    qtbot, model: FileListModel, tmp_path: Path
):
    src = tmp_path / "note.txt"
    src.write_text("top secret note", encoding="utf-8")

    with qtbot.waitSignal(model._age.encryptFinished, timeout=10000) as enc_blk:
        model._age.encrypt_single_async(
            "enc-note", src, mode="password", passphrase="valid-password-123"
        )
    enc_path = Path(enc_blk.args[2])

    model.addUrls([str(enc_path)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    # Wrong password -> status becomes "error"
    model.decryptWithPassword(str(enc_path), "wrong-password")
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=10000)
    assert model.data(model.index(0, 0), FileListModel.StatusRole) == "error"
    assert not (tmp_path / "note (1).txt").exists()

    # Correct password -> status becomes "done", row renames to decrypted output, stays in encrypted section
    model.decryptWithPassword(str(enc_path), "valid-password-123")
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=10000)
    decrypted = tmp_path / "note (1).txt"
    assert decrypted.is_file()
    assert decrypted.read_text(encoding="utf-8") == "top secret note"
    assert model.data(model.index(0, 0), FileListModel.StatusRole) == "done"
    assert model.data(model.index(0, 0), FileListModel.NameRole) == "note (1).txt"
    assert model.data(model.index(0, 0), FileListModel.FullPathRole) == str(decrypted)
    assert model.data(model.index(0, 0), FileListModel.SectionRole) == "encrypted"


def test_decrypt_with_all_stored_keys_and_url_keyfile(
    qtbot, model: FileListModel, isolated_repo: KeyRepository, tmp_path: Path
):
    # Generate 2 real PQ identity keys
    key1_path = tmp_path / "key1.key"
    key2_path = tmp_path / "key2.key"
    with qtbot.waitSignal(model._age.keyGenerated, timeout=5000) as g1:
        model._age.generate_key_async("Key1", "PQ", key1_path)
    with qtbot.waitSignal(model._age.keyGenerated, timeout=5000) as g2:
        model._age.generate_key_async("Key2", "PQ", key2_path)
    pub1 = g1.args[2]
    pub2 = g2.args[2]

    # Insert into isolated repo: a recipient-only entry, a missing file entry, and valid key2
    isolated_repo.insert(
        "RecipientOnly", "PQ", pub1, str(tmp_path / "pub1.pub"), is_recipient=True
    )
    isolated_repo.insert(
        "MissingKey",
        "PQ",
        "age1pq1missing0000000000000000000000000000000000000000000000000",
        str(tmp_path / "gone.key"),
        is_recipient=False,
    )
    isolated_repo.insert("ValidKey2", "PQ", pub2, str(key2_path), is_recipient=False)

    # Encrypt payload specifically for Key2
    src = tmp_path / "vault.dat"
    src.write_bytes(b"vault-contents-xyz")
    with qtbot.waitSignal(model._age.encryptFinished, timeout=10000) as enc_blk:
        model._age.encrypt_single_async(
            "enc-vault", src, mode="key", recipient_strings=[pub2]
        )
    enc_path = Path(enc_blk.args[2])

    model.addUrls([str(enc_path)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    # 1. Decrypt using "all_stored" (picks up ValidKey2 from isolated SQLite DB)
    model.decryptWithKey(str(enc_path), "all_stored")
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=10000)
    dec1 = tmp_path / "vault (1).dat"
    assert dec1.is_file()
    assert dec1.read_bytes() == b"vault-contents-xyz"
    assert model.data(model.index(0, 0), FileListModel.StatusRole) == "done"
    assert model.data(model.index(0, 0), FileListModel.NameRole) == "vault (1).dat"

    # 2. Re-queue enc_path and decrypt using explicit file:// URL to key2_path -> creates vault (2).dat
    model.clear()
    model.addUrls([str(enc_path)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    model.decryptWithKey(
        str(enc_path), "url", QUrl.fromLocalFile(str(key2_path)).toString()
    )
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=10000)
    dec2 = tmp_path / "vault (2).dat"
    assert dec2.is_file()
    assert dec2.read_bytes() == b"vault-contents-xyz"
    assert model.data(model.index(0, 0), FileListModel.StatusRole) == "done"
    assert model.data(model.index(0, 0), FileListModel.NameRole) == "vault (2).dat"


# ---------------------------------------------------------------------------
# 5. Secure Passphrase Generator & Clipboard Integration
# ---------------------------------------------------------------------------


def test_generate_passphrase_pq_modes(model: FileListModel):
    # Default: 28-char CSPRNG (~174 bits) with all 4 character classes
    p_chars = model.generatePassphrase(False)
    assert len(p_chars) == 28
    assert any(c.islower() for c in p_chars)
    assert any(c.isupper() for c in p_chars)
    assert any(c.isdigit() for c in p_chars)
    assert any(c in "!@#$%^&*-_=+?" for c in p_chars)

    # Word mode: 10 EFF diceware words (~129 bits)
    p_words = model.generatePassphrase(True)
    words = p_words.split("-")
    assert len(words) == 10
    assert all(len(w) >= 3 for w in words)

    # Consecutive calls produce distinct outputs
    assert model.generatePassphrase(False) != model.generatePassphrase(False)
    assert model.generatePassphrase(True) != model.generatePassphrase(True)


def test_copy_to_clipboard_and_roundtrip_encryption(
    qtbot, model: FileListModel, tmp_path: Path
):
    from PySide6.QtGui import QGuiApplication

    generated = model.generatePassphrase(False)
    model.copyToClipboard(generated)

    clipboard = QGuiApplication.clipboard()
    assert clipboard is not None
    assert clipboard.text() == generated

    # Verify generated passphrase works end-to-end with real `age` encryption & decryption
    secret_file = tmp_path / "generated_pass_test.txt"
    secret_file.write_text("protected with generated passphrase", encoding="utf-8")

    model.addUrls([str(secret_file)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    model.encryptUnencrypted(
        as_tar=False,
        method="passphrase",
        stored_public_keys=[],
        passphrase=generated,
    )
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=15000)

    encrypted_path = tmp_path / "generated_pass_test.txt.age"
    assert encrypted_path.is_file()

    model.clear()
    model.addUrls([str(encrypted_path)])
    with qtbot.waitSignal(model.inspectionCompleted, timeout=5000):
        model.inspectAll()

    model.decryptWithPassword(str(encrypted_path), generated)
    qtbot.waitUntil(lambda: not model.isProcessing, timeout=10000)

    decrypted_path = tmp_path / "generated_pass_test (1).txt"
    assert decrypted_path.is_file()
    assert (
        decrypted_path.read_text(encoding="utf-8")
        == "protected with generated passphrase"
    )
