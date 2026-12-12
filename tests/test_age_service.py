import os
import shutil
import subprocess
import sys
import tarfile
from pathlib import Path

import pytest

from services.age_service import AgeService, make_non_destructive_path

BIN_DIR = Path(__file__).resolve().parent.parent / "bin"
AGE_BINARIES = ("age", "age-keygen", "age-inspect", "age-plugin-batchpass")


def _expected_bin_path(name: str) -> Path:
    exe = f"{name}.exe" if sys.platform == "win32" else name
    return (BIN_DIR / exe).resolve()


@pytest.fixture
def service(qtbot, monkeypatch):
    """Provide AgeService strictly wired to QuantEnc/bin/ (never system PATH for age)."""
    assert BIN_DIR.is_dir(), f"Expected bin/ directory at {BIN_DIR}"

    exe_suffix = ".exe" if sys.platform == "win32" else ""
    filtered_path = []
    for entry in os.environ.get("PATH", "").split(os.pathsep):
        if not entry:
            continue
        entry_path = Path(entry)
        if any((entry_path / f"{tool}{exe_suffix}").is_file() for tool in AGE_BINARIES):
            continue
        filtered_path.append(entry)
    monkeypatch.setenv("PATH", os.pathsep.join(filtered_path))

    svc = AgeService()
    assert svc.bin_dir.resolve() == BIN_DIR.resolve()

    for tool in AGE_BINARIES:
        expected = _expected_bin_path(tool)
        assert expected.is_file(), f"Missing required binary in bin/: {expected}"
        resolved = Path(svc._binary_path(tool)).resolve()
        assert resolved == expected, (
            f"{tool} resolved to {resolved}, expected {expected}"
        )

    return svc


# ---------------------------------------------------------------------------
# 1. Pure Path & Argument Helpers
# ---------------------------------------------------------------------------
def test_make_non_destructive_path(tmp_path: Path):
    plain = tmp_path / "document.pdf"
    assert make_non_destructive_path(plain) == plain
    plain.write_bytes(b"v1")
    assert make_non_destructive_path(plain) == tmp_path / "document (1).pdf"
    (tmp_path / "document (1).pdf").write_bytes(b"v2")
    assert make_non_destructive_path(plain) == tmp_path / "document (2).pdf"

    single_age = tmp_path / "article.pdf.age"
    single_age.write_bytes(b"v1")
    assert make_non_destructive_path(single_age) == tmp_path / "article.pdf (1).age"
    (tmp_path / "article.pdf (1).age").write_bytes(b"v2")
    assert (
        make_non_destructive_path(tmp_path / "article.pdf (1).age")
        == tmp_path / "article.pdf (2).age"
    )

    tar_age = tmp_path / "backup.tar.age"
    tar_age.write_bytes(b"v1")
    assert make_non_destructive_path(tar_age) == tmp_path / "backup (1).tar.age"

    no_ext = tmp_path / "README"
    no_ext.write_bytes(b"v1")
    assert make_non_destructive_path(no_ext) == tmp_path / "README (1)"


def test_build_encrypt_args_validation(service: AgeService, tmp_path: Path):
    out = tmp_path / "out.age"

    args, env, err = service._build_encrypt_args(out, "key", [])
    assert err != ""
    assert args == []
    assert env is None

    # Legacy X25519 recipient string must be rejected
    args, env, err = service._build_encrypt_args(
        out,
        "key",
        recipient_strings=[
            "age1ql3z7hjy54pw3hyww5ayyfg7zqgvc7w3j2elw8zmrj2kg5sfn9aqmcac8p"
        ],
    )
    assert err != ""
    assert args == []

    # Duplicate PQ recipients (including case differences) must be deduplicated
    pq_a = "age1pq1testrecipientaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    pq_b = "age1pq1testrecipientbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    args, env, err = service._build_encrypt_args(
        out,
        "key",
        recipient_strings=[f"  {pq_a}  ", pq_a.upper(), pq_b],
    )
    assert err == ""
    assert args == ["-e", "-o", str(out), "-r", pq_a, "-r", pq_b]

    args, env, err = service._build_encrypt_args(out, "password")
    assert err == ""
    assert args == ["-e", "-j", "batchpass", "-o", str(out)]


# ---------------------------------------------------------------------------
# 2. Key Generation & Extraction (X25519, Post-Quantum PQ, and SSH)
# ---------------------------------------------------------------------------
def test_generate_and_extract_pq_keys_and_reject_x25519_generation(
    qtbot, service: AgeService, tmp_path: Path
):
    # Non-PQ key generation must be rejected
    with qtbot.waitSignal(service.errorOccurred, timeout=5000) as x_err:
        service.generate_key_async("Legacy", "X25519", tmp_path / "x25519.key")
    assert "post-quantum" in x_err.args[0].lower()

    key_file = tmp_path / "identity_pq.key"
    with qtbot.waitSignal(service.keyGenerated, timeout=5000) as gen_sig:
        service.generate_key_async("MyKey", "PQ", key_file)

    name, emitted_type, pub_key, out_path, is_recipient = gen_sig.args
    assert name == "MyKey"
    assert emitted_type == "PQ"
    assert pub_key.startswith("age1pq1")
    assert Path(out_path) == key_file
    assert is_recipient is False
    assert key_file.is_file()

    # Duplicate path must emit errorOccurred instead of overwriting
    with qtbot.waitSignal(service.errorOccurred, timeout=5000) as dup_sig:
        service.generate_key_async("MyKey", "PQ", key_file)
    assert "already exists" in dup_sig.args[0]

    # Extract public key from PQ private keyfile
    with qtbot.waitSignal(service.keyExtracted, timeout=5000) as ext_priv_sig:
        service.extract_public_key_async("ExtractedPriv", key_file)

    assert ext_priv_sig.args == [
        "ExtractedPriv",
        "PQ",
        pub_key,
        str(key_file),
        False,
    ]

    # Extract public key from PQ recipient .pub file
    pub_file = tmp_path / "recipient_pq.pub"
    pub_file.write_text(f"# comment\n{pub_key}\n", encoding="utf-8")

    with qtbot.waitSignal(service.keyExtracted, timeout=5000) as ext_pub_sig:
        service.extract_public_key_async("ExtractedPub", pub_file)

    assert ext_pub_sig.args == ["ExtractedPub", "PQ", pub_key, str(pub_file), True]

    # Legacy X25519 public-only .pub file must be rejected
    legacy_pub = tmp_path / "legacy_x25519.pub"
    legacy_pub.write_text(
        "age1ql3z7hjy54pw3hyww5ayyfg7zqgvc7w3j2elw8zmrj2kg5sfn9aqmcac8p\n",
        encoding="utf-8",
    )
    with qtbot.waitSignal(service.errorOccurred, timeout=5000) as leg_pub_err:
        service.extract_public_key_async("LegacyPub", legacy_pub)
    assert "post-quantum" in leg_pub_err.args[0].lower()


def test_extract_key_error_cases(qtbot, service: AgeService, tmp_path: Path):
    missing = tmp_path / "does_not_exist.key"
    with qtbot.waitSignal(service.errorOccurred, timeout=5000) as missing_sig:
        service.extract_public_key_async("Missing", missing)
    assert "not found" in missing_sig.args[0].lower()

    empty_key = tmp_path / "empty.key"
    empty_key.write_text("# only comments\n   \n", encoding="utf-8")
    with qtbot.waitSignal(service.errorOccurred, timeout=5000) as empty_sig:
        service.extract_public_key_async("Empty", empty_key)
    assert "empty" in empty_sig.args[0].lower()


def test_oversized_and_binary_keyfiles_rejected_fast(
    qtbot, service: AgeService, tmp_path: Path
):
    # 1. Oversized file (> 256 KB) must be rejected immediately without reading into RAM
    huge_file = tmp_path / "huge_video.mp4"
    huge_file.write_bytes(b"A" * (300 * 1024))

    with qtbot.waitSignal(service.errorOccurred, timeout=2000) as import_sig:
        service.extract_public_key_async("HugeImport", huge_file)
    assert "too large" in import_sig.args[0].lower()

    payload = tmp_path / "secret.txt"
    payload.write_text("hello", encoding="utf-8")

    with qtbot.waitSignal(service.decryptFinished, timeout=2000) as dec_sig:
        service.decrypt_with_keys_async("huge-ident", payload, [str(huge_file)])
    assert dec_sig.args[1] is False
    assert "too large" in dec_sig.args[3].lower()

    # 2. Binary file containing NUL bytes must also be rejected cleanly
    bin_file = tmp_path / "random.bin"
    bin_file.write_bytes(b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR")

    with qtbot.waitSignal(service.errorOccurred, timeout=2000) as bin_sig:
        service.extract_public_key_async("BinImport", bin_file)
    assert "binary" in bin_sig.args[0].lower()


def test_ssh_ed25519_key_extraction_and_roundtrip(
    qtbot, service: AgeService, tmp_path: Path
):
    ssh_keygen = shutil.which("ssh-keygen")
    assert ssh_keygen is not None, "ssh-keygen must be available on system PATH"

    ssh_priv = tmp_path / "id_ed25519_test"
    subprocess.run(
        [ssh_keygen, "-t", "ed25519", "-N", "", "-f", str(ssh_priv), "-q"],
        check=True,
    )
    ssh_pub = tmp_path / "id_ed25519_test.pub"
    assert ssh_priv.is_file() and ssh_pub.is_file()

    # 1. Public-only SSH .pub file must be rejected
    with qtbot.waitSignal(service.errorOccurred, timeout=5000) as pub_err:
        service.extract_public_key_async("SSHPub", ssh_pub)
    assert "deprecated ssh public keys" in pub_err.args[0].lower()

    # 2. Extract from private key with sibling .pub (for legacy decryption)
    with qtbot.waitSignal(service.keyExtracted, timeout=5000) as sib_sig:
        service.extract_public_key_async("SSHSibling", ssh_priv)
    assert sib_sig.args[1] == "SSH-Ed25519"
    assert sib_sig.args[4] is False

    # 3. Extract from private key WITHOUT sibling .pub (exercises ssh-keygen -y on PATH)
    ssh_pub.unlink()
    with qtbot.waitSignal(service.keyExtracted, timeout=5000) as cli_sig:
        service.extract_public_key_async("SSHCli", ssh_priv)
    assert cli_sig.args[1] == "SSH-Ed25519"
    assert cli_sig.args[2].startswith("ssh-ed25519 ")
    assert cli_sig.args[4] is False

    # 4. Encrypting with deprecated SSH recipient string must be blocked, while decrypting legacy SSH archives still works
    payload = tmp_path / "ssh_secret.txt"
    payload.write_text("encrypted with ssh-ed25519", encoding="utf-8")

    with qtbot.waitSignal(service.encryptFinished, timeout=5000) as enc_blocked:
        service.encrypt_single_async(
            job_id="ssh-enc-blocked",
            source_path=payload,
            mode="key",
            recipient_strings=[cli_sig.args[2]],
        )
    assert enc_blocked.args[1] is False
    assert "post-quantum" in enc_blocked.args[3].lower()

    # Create a legacy SSH-encrypted file directly via CLI without AGE_PQC_REQUIRED to verify decryption
    legacy_enc = tmp_path / "ssh_secret.txt.age"
    subprocess.run(
        [
            str(_expected_bin_path("age")),
            "-e",
            "-r",
            cli_sig.args[2],
            "-o",
            str(legacy_enc),
            str(payload),
        ],
        env={**os.environ, "AGE_PQC_REQUIRED": ""},
        check=True,
    )

    with qtbot.waitSignal(service.decryptFinished, timeout=5000) as dec_sig:
        service.decrypt_with_keys_async("ssh-dec", legacy_enc, [str(ssh_priv)])
    assert dec_sig.args[1] is True, dec_sig.args[3]
    assert (
        Path(dec_sig.args[2]).read_text(encoding="utf-8")
        == "encrypted with ssh-ed25519"
    )


# ---------------------------------------------------------------------------
# 3. File Inspection (`age-inspect --json`)
# ---------------------------------------------------------------------------
def test_inspect_unencrypted_file(qtbot, service: AgeService, tmp_path: Path):
    plain = tmp_path / "plain.txt"
    plain.write_text("just plain text", encoding="utf-8")

    with qtbot.waitSignal(service.fileInspectionResult, timeout=5000) as sig:
        service.inspect_file_async(plain)

    file_path, state, detail, stanzas = sig.args
    assert Path(file_path) == plain
    assert state == "unencrypted"
    assert detail == "Plain file"
    assert stanzas == []


# ---------------------------------------------------------------------------
# 4. Single-File Key & Passphrase Encryption / Decryption Round-Trips
# ---------------------------------------------------------------------------
def test_key_encrypt_inspect_decrypt_and_wrong_key(
    qtbot, service: AgeService, tmp_path: Path
):
    alice_key = tmp_path / "alice.key"
    bob_key = tmp_path / "bob.key"

    with qtbot.waitSignal(service.keyGenerated, timeout=5000) as alice_sig:
        service.generate_key_async("Alice", "PQ", alice_key)
    alice_pub = alice_sig.args[2]

    with qtbot.waitSignal(service.keyGenerated, timeout=5000) as bob_sig:
        service.generate_key_async("Bob", "PQ", bob_key)
    bob_pub = bob_sig.args[2]

    # >1.2 MB payload exercises direct file I/O & output-growth progress polling
    source = tmp_path / "large_secret.bin"
    original_bytes = os.urandom(1_250_000)
    source.write_bytes(original_bytes)

    progress_updates: list[float] = []
    service.operationProgress.connect(
        lambda jid, val: progress_updates.append(val) if jid == "job-key-1" else None
    )

    with qtbot.waitSignal(service.encryptFinished, timeout=10000) as enc_sig:
        service.encrypt_single_async(
            job_id="job-key-1",
            source_path=source,
            mode="key",
            recipient_strings=[alice_pub, bob_pub, alice_pub.upper()],
        )

    job_id, ok, out_str, err = enc_sig.args
    assert job_id == "job-key-1"
    assert ok is True, err
    enc_path = Path(out_str)
    assert enc_path == tmp_path / "large_secret.bin.age"
    assert progress_updates and progress_updates[-1] == pytest.approx(1.0)
    assert progress_updates == sorted(progress_updates)

    # Inspect encrypted file -> PQ Key with exactly 2 unique recipients (no duplicates)
    with qtbot.waitSignal(service.fileInspectionResult, timeout=5000) as insp_sig:
        service.inspect_file_async(enc_path)
    assert insp_sig.args[1] == "encrypted_key"
    assert insp_sig.args[2] == "PQ Key"
    assert len(insp_sig.args[3]) == 2
    assert any("mlkem" in s.lower() for s in insp_sig.args[3])

    # Wrong key must fail and clean up partial output
    unrelated_key = tmp_path / "eve.key"
    with qtbot.waitSignal(service.keyGenerated, timeout=5000):
        service.generate_key_async("Eve", "PQ", unrelated_key)

    with qtbot.waitSignal(service.decryptFinished, timeout=10000) as wrong_dec:
        service.decrypt_with_keys_async("job-key-wrong", enc_path, [str(unrelated_key)])
    assert wrong_dec.args[1] is False
    assert wrong_dec.args[2] == ""
    assert not (tmp_path / "large_secret (1).bin").exists()

    # Valid key succeeds non-destructively (creates 'large_secret (1).bin')
    dec_progress: list[float] = []
    service.operationProgress.connect(
        lambda jid, val: dec_progress.append(val) if jid == "job-key-good" else None
    )

    with qtbot.waitSignal(service.decryptFinished, timeout=10000) as good_dec:
        service.decrypt_with_keys_async("job-key-good", enc_path, [str(alice_key)])
    assert good_dec.args[1] is True, good_dec.args[3]
    dec_path = Path(good_dec.args[2])
    assert dec_path == tmp_path / "large_secret (1).bin"
    assert dec_path.read_bytes() == original_bytes
    assert dec_progress and dec_progress[-1] == pytest.approx(1.0)
    assert dec_progress == sorted(dec_progress)


def test_passphrase_encrypt_inspect_decrypt_and_wrong_passphrase(
    qtbot, service: AgeService, tmp_path: Path
):
    source = tmp_path / "notes.txt"
    source.write_text("Passphrase protected content", encoding="utf-8")

    with qtbot.waitSignal(service.encryptFinished, timeout=10000) as enc_sig:
        service.encrypt_single_async(
            job_id="job-pass-enc",
            source_path=source,
            mode="password",
            passphrase="correct-horse-battery-staple",
        )

    assert enc_sig.args[1] is True, enc_sig.args[3]
    enc_path = Path(enc_sig.args[2])
    assert enc_path.name == "notes.txt.age"

    with qtbot.waitSignal(service.fileInspectionResult, timeout=5000) as insp_sig:
        service.inspect_file_async(enc_path)
    assert insp_sig.args[1] == "encrypted_password"
    assert "scrypt" in [s.lower() for s in insp_sig.args[3]]

    # Wrong passphrase fails cleanly
    with qtbot.waitSignal(service.decryptFinished, timeout=10000) as bad_dec:
        service.decrypt_with_password_async(
            "job-pass-bad", enc_path, "wrong-passphrase"
        )
    assert bad_dec.args[1] is False
    assert not (tmp_path / "notes (1).txt").exists()

    # Correct passphrase succeeds
    with qtbot.waitSignal(service.decryptFinished, timeout=10000) as good_dec:
        service.decrypt_with_password_async(
            "job-pass-good", enc_path, "correct-horse-battery-staple"
        )
    assert good_dec.args[1] is True, good_dec.args[3]
    dec_path = Path(good_dec.args[2])
    assert dec_path.name == "notes (1).txt"
    assert dec_path.read_text(encoding="utf-8") == "Passphrase protected content"


# ---------------------------------------------------------------------------
# 5. Batch .tar.age Archiving & Duplicate Filename Collision Handling
# ---------------------------------------------------------------------------
def test_batch_tar_encrypt_and_decrypt_with_duplicate_filenames(
    qtbot, service: AgeService, tmp_path: Path
):
    dir_a = tmp_path / "folder_a"
    dir_b = tmp_path / "folder_b"
    dir_a.mkdir()
    dir_b.mkdir()

    file_1 = dir_a / "report.txt"
    file_2 = dir_b / "report.txt"  # Deliberate duplicate basename across folders
    file_3 = dir_a / "summary.md"

    file_1.write_text("from folder A", encoding="utf-8")
    file_2.write_text("from folder B", encoding="utf-8")
    file_3.write_text("# Summary", encoding="utf-8")

    key_file = tmp_path / "batch.key"
    with qtbot.waitSignal(service.keyGenerated, timeout=5000) as key_sig:
        service.generate_key_async("BatchKey", "PQ", key_file)
    pub_key = key_sig.args[2]

    progress_updates: list[float] = []
    service.operationProgress.connect(
        lambda jid, val: progress_updates.append(val) if jid == "job-batch-1" else None
    )

    with qtbot.waitSignal(service.encryptFinished, timeout=10000) as enc_sig:
        service.encrypt_batch_tar_async(
            job_id="job-batch-1",
            source_paths=[file_1, file_2, file_3],
            archive_stem="release_bundle.tar.age",
            mode="key",
            recipient_strings=[pub_key],
        )

    assert enc_sig.args[1] is True, enc_sig.args[3]
    tar_age_path = Path(enc_sig.args[2])
    assert tar_age_path == dir_a / "release_bundle.tar.age"
    assert progress_updates and progress_updates[-1] == pytest.approx(1.0)
    assert progress_updates == sorted(progress_updates)

    # Ensure temporary .tmp.tar was deleted after encryption
    leftover_tmps = list(dir_a.glob("*.tmp.tar"))
    assert leftover_tmps == []

    # Decrypt .tar.age and inspect archive members
    with qtbot.waitSignal(service.decryptFinished, timeout=10000) as dec_sig:
        service.decrypt_with_keys_async("job-batch-dec", tar_age_path, [str(key_file)])

    assert dec_sig.args[1] is True, dec_sig.args[3]
    decrypted_tar = Path(dec_sig.args[2])
    assert decrypted_tar.name == "release_bundle.tar"

    with tarfile.open(decrypted_tar, "r") as tf:
        names = sorted(tf.getnames())
        assert names == ["report (1).txt", "report.txt", "summary.md"]
        assert tf.extractfile("report.txt").read().decode("utf-8") == "from folder A"
        assert (
            tf.extractfile("report (1).txt").read().decode("utf-8") == "from folder B"
        )
        assert tf.extractfile("summary.md").read().decode("utf-8") == "# Summary"


# ---------------------------------------------------------------------------
# 6. Output-Growth Progress Timer & Dash-Prefixed Filename Safety
# ---------------------------------------------------------------------------
def test_output_progress_polling_emits_intermediate_ticks(
    qtbot, service: AgeService, tmp_path: Path
):
    """Verify 150ms QTimer polling emits monotonic progress as output grows on disk."""
    from PySide6.QtCore import QProcess

    source = tmp_path / "source.bin"
    source.write_bytes(b"x" * 1000)
    out = tmp_path / "out.bin"

    updates: list[float] = []
    service.operationProgress.connect(
        lambda jid, val: updates.append(val) if jid == "poll-job" else None
    )

    # Simulate an active QProcess while growing the output file on disk
    proc = QProcess(service)
    service._track_output_progress(proc, source, out, "poll-job")
    proc.started.emit()

    out.write_bytes(b"x" * 400)
    qtbot.wait(220)
    out.write_bytes(b"x" * 800)
    qtbot.wait(220)
    proc.finished.emit(0, QProcess.ExitStatus.NormalExit)

    assert len(updates) >= 2
    assert updates == sorted(updates)
    assert all(0.0 < u <= 0.99 for u in updates)


def test_dash_prefixed_filename_encrypt_and_decrypt(
    qtbot, service: AgeService, tmp_path: Path
):
    """Ensure .resolve() prevents filenames starting with '-' from acting as CLI flags."""
    dash_file = tmp_path / "-leading-dash.txt"
    dash_file.write_text("dash filename safety test", encoding="utf-8")

    with qtbot.waitSignal(service.encryptFinished, timeout=10000) as enc_sig:
        service.encrypt_single_async(
            job_id="dash-enc",
            source_path=dash_file,
            mode="password",
            passphrase="dash-test-passphrase",
        )
    assert enc_sig.args[1] is True, enc_sig.args[3]
    enc_path = Path(enc_sig.args[2])

    with qtbot.waitSignal(service.decryptFinished, timeout=10000) as dec_sig:
        service.decrypt_with_password_async(
            "dash-dec", enc_path, "dash-test-passphrase"
        )
    assert dec_sig.args[1] is True, dec_sig.args[3]
    assert (
        Path(dec_sig.args[2]).read_text(encoding="utf-8") == "dash filename safety test"
    )
