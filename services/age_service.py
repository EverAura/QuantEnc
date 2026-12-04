import json
import os
import re
import shutil
import sys
import tarfile
from collections.abc import Callable
from pathlib import Path

from PySide6.QtCore import (
    QCoreApplication,
    QObject,
    QProcess,
    QProcessEnvironment,
    QRunnable,
    QThreadPool,
    QTimer,
    Signal,
)
from shiboken6 import isValid


def is_pq_recipient(pub_key: str) -> bool:
    """Return True only for standard hybrid post-quantum age recipients (age1pq1...)."""
    return pub_key.strip().lower().startswith("age1pq1")


def make_non_destructive_path(target: Path) -> Path:
    """Return a non-colliding file path next to the target."""
    if not target.exists():
        return target

    name = target.name.strip()
    if name.lower().endswith(".tar.age"):
        stem, suffix = name[: -len(".tar.age")], name[-len(".tar.age") :]
    elif name.lower().endswith(".age"):
        stem, suffix = name[: -len(".age")], name[-len(".age") :]
    elif "." in name and not name.startswith("."):
        dot_idx = name.rfind(".")
        stem, suffix = name[:dot_idx], name[dot_idx:]
    else:
        stem, suffix = name, ""

    # Strip any trailing " (N)" counter from stem so collisions increment cleanly
    stem = re.sub(r"\s+\(\d+\)$", "", stem)

    counter = 1
    while True:
        candidate = target.with_name(f"{stem} ({counter}){suffix}")
        if not candidate.exists():
            return candidate
        counter += 1


def _read_first_non_empty_line(path: Path) -> str:
    """Safely return the first non-empty stripped line of a text file, or ''."""
    raw, err = _read_bounded_key_text(path)
    if err or not raw:
        return ""
    for line in raw.splitlines():
        stripped = line.strip()
        if stripped:
            return stripped
    return ""


MAX_KEYFILE_BYTES = 256 * 1024  # 256 KB ceiling; prevents UI freeze on huge files


def _read_bounded_key_text(path: Path) -> tuple[str, str]:
    """
    Safely read up to MAX_KEYFILE_BYTES from a keyfile without blocking or OOMing
    on multi-gigabyte files. Returns (text, error_message).
    """
    try:
        size = path.stat().st_size
    except OSError as exc:
        return "", f"Cannot access keyfile '{path.name}': {exc}"

    if size == 0:
        return "", f"Keyfile is empty: {path.name}"
    if size > MAX_KEYFILE_BYTES:
        return (
            "",
            f"Selected file '{path.name}' is too large to be a keyfile (max 256 KB).",
        )

    try:
        with open(path, "rb") as fp:
            raw_bytes = fp.read(MAX_KEYFILE_BYTES)
    except OSError as exc:
        return "", f"Cannot read keyfile '{path.name}': {exc}"

    if b"\x00" in raw_bytes:
        return (
            "",
            f"Selected file '{path.name}' appears to be a binary file, not a valid key.",
        )

    return raw_bytes.decode("utf-8", errors="ignore"), ""


def _terminate_processes(processes: list[QProcess]) -> None:
    """Safely terminate and reap any still-running QProcess instances."""
    for proc in list(processes):
        if isValid(proc) and proc.state() != QProcess.ProcessState.NotRunning:
            proc.kill()
            proc.waitForFinished(1000)
    processes.clear()


class _ProgressFileWrapper:
    """Wraps a writable binary file object to report byte progress while tarring."""

    def __init__(self, raw_fp, total_bytes: int, on_progress: Callable[[float], None]):
        self._fp = raw_fp
        self._total = max(total_bytes, 1)
        self._written = 0
        self._on_progress = on_progress
        self._last_reported = -1.0

    def write(self, data: bytes) -> int:
        n = self._fp.write(data)
        self._written += n
        ratio = min(self._written / self._total, 1.0)
        if ratio - self._last_reported >= 0.01 or ratio >= 1.0:
            self._last_reported = ratio
            self._on_progress(ratio)
        return n

    def tell(self) -> int:
        return self._fp.tell()

    def flush(self) -> None:
        self._fp.flush()

    def close(self) -> None:
        self._fp.close()


class _TarWorkerSignals(QObject):
    progress = Signal(str, float)  # job_id, scaled_progress (0.0 -> 0.5)
    finished = Signal(str, bool, str)  # job_id, success, error_message


class _TarArchiveWorker(QRunnable):
    """Builds a .tar archive off the main GUI thread so QML never stalls."""

    def __init__(
        self,
        job_id: str,
        files: list[Path],
        temp_tar: Path,
        signals: _TarWorkerSignals,
    ):
        super().__init__()
        self.job_id = job_id
        self.files = files
        self.temp_tar = temp_tar
        self.signals = signals

    def _emit_progress(self, ratio: float) -> None:
        if isValid(self.signals):
            self.signals.progress.emit(self.job_id, ratio * 0.5)

    def _emit_finished(self, success: bool, error_message: str) -> None:
        if isValid(self.signals):
            self.signals.finished.emit(self.job_id, success, error_message)

    def run(self) -> None:
        try:
            total_input_bytes = sum(p.stat().st_size for p in self.files)
            seen_names: dict[str, int] = {}
            with open(self.temp_tar, "wb") as raw_fp:
                wrapped_fp = _ProgressFileWrapper(
                    raw_fp,
                    total_input_bytes,
                    self._emit_progress,
                )
                with tarfile.open(fileobj=wrapped_fp, mode="w") as tf:
                    for fpath in self.files:
                        arcname = fpath.name
                        if arcname in seen_names:
                            seen_names[arcname] += 1
                            p_obj = Path(arcname)
                            arcname = (
                                f"{p_obj.stem} ({seen_names[arcname]}){p_obj.suffix}"
                            )
                        else:
                            seen_names[arcname] = 0
                        tf.add(fpath, arcname=arcname)
        except Exception as exc:
            self.temp_tar.unlink(missing_ok=True)
            self._emit_finished(False, f"Failed to create tar archive: {exc}")
            return

        self._emit_finished(True, "")


class AgeService(QObject):
    # Key management signals
    keyGenerated = Signal(
        str, str, str, str, bool
    )  # name, key_type, public_key, file_path, is_recipient
    keyExtracted = Signal(
        str, str, str, str, bool
    )  # name, key_type, public_key, file_path, is_recipient

    # File inspection & encryption/decryption signals
    fileInspected = Signal(str, dict)  # file_path, parsed_json_metadata
    fileInspectionResult = Signal(
        str, str, str, list
    )  # file_path, state ("unencrypted"|"encrypted_password"|"encrypted_key"), detail, stanza_types
    operationProgress = Signal(str, float)  # job_id, progress (0.0 -> 1.0)
    encryptFinished = Signal(
        str, bool, str, str
    )  # job_id, success, output_path, error_message
    decryptFinished = Signal(
        str, bool, str, str
    )  # job_id, success, output_path, error_message

    operationFinished = Signal(bool, str)  # success, message
    errorOccurred = Signal(str)  # error_message

    def __init__(self, bin_dir: Path | None = None, parent=None):
        super().__init__(parent)
        self.bin_dir = bin_dir or (Path(__file__).resolve().parent.parent / "bin")
        active_processes: list[QProcess] = []
        self._active_processes = active_processes
        self._active_worker_signals: list[_TarWorkerSignals] = []

        # Capture plain list in standalone closure so `destroyed` never touches dead `self`
        self.destroyed.connect(lambda *_: _terminate_processes(active_processes))
        app = QCoreApplication.instance()
        if app is not None:
            app.aboutToQuit.connect(lambda: _terminate_processes(active_processes))

    def _binary_path(self, name: str) -> str:
        exe = f"{name}.exe" if sys.platform == "win32" else name
        local = self.bin_dir / exe
        if local.is_file():
            return str(local)
        found = shutil.which(name)
        return found or ""

    def _create_process(self, extra_env: dict[str, str] | None = None) -> QProcess:
        proc = QProcess(self)
        env = QProcessEnvironment.systemEnvironment()
        current_path = env.value("PATH", "")
        env.insert("PATH", f"{self.bin_dir}{os.pathsep}{current_path}")
        env.insert("AGE_PQC_REQUIRED", "ALLOW_ONLY_DECRYPT")
        if extra_env:
            for k, v in extra_env.items():
                env.insert(k, v)
        proc.setProcessEnvironment(env)

        self._active_processes.append(proc)
        return proc

    def _cleanup_process(self, proc: QProcess) -> None:
        if proc in self._active_processes:
            self._active_processes.remove(proc)
        if isValid(proc):
            proc.deleteLater()

    @staticmethod
    def _attach_pipe_readers(
        proc: QProcess,
        stdout_chunks: list[bytes] | None = None,
        stderr_chunks: list[bytes] | None = None,
    ) -> None:
        """Drain stdout/stderr incrementally while guarding against deleted QProcess wrappers."""
        if stdout_chunks is not None:

            def on_read_stdout() -> None:
                if isValid(proc):
                    data = bytes(proc.readAllStandardOutput())
                    if data:
                        stdout_chunks.append(data)

            proc.readyReadStandardOutput.connect(on_read_stdout)

        if stderr_chunks is not None:

            def on_read_stderr() -> None:
                if isValid(proc):
                    data = bytes(proc.readAllStandardError())
                    if data:
                        stderr_chunks.append(data)

            proc.readyReadStandardError.connect(on_read_stderr)

    @staticmethod
    def _format_process_error(err: QProcess.ProcessError, binary_name: str) -> str:
        mapping = {
            QProcess.ProcessError.FailedToStart: f"Failed to start '{binary_name}' (missing or not executable).",
            QProcess.ProcessError.Crashed: f"'{binary_name}' crashed unexpectedly.",
            QProcess.ProcessError.Timedout: f"'{binary_name}' timed out.",
            QProcess.ProcessError.WriteError: f"Failed writing data to '{binary_name}'.",
            QProcess.ProcessError.ReadError: f"Failed reading output from '{binary_name}'.",
        }
        return mapping.get(err, f"Process error while running '{binary_name}'.")

    # -------------------------------------------------------------------------
    # Non-Blocking Output File Growth Progress Tracking (150ms QTimer)
    # -------------------------------------------------------------------------
    def _track_output_progress(
        self,
        proc: QProcess,
        source_path: Path,
        out_path: Path,
        job_id: str,
        progress_offset: float = 0.0,
        progress_scale: float = 1.0,
    ) -> None:
        """Poll output file growth on a 150ms timer—zero GUI-thread disk reads or pipe overhead."""
        try:
            total_size = max(source_path.stat().st_size, 1)
        except OSError:
            total_size = 1

        last_emitted = -1.0
        timer = QTimer(proc)
        timer.setInterval(150)

        def on_tick() -> None:
            nonlocal last_emitted
            if not isValid(self) or not isValid(proc):
                timer.stop()
                return
            try:
                written = out_path.stat().st_size
            except OSError:
                return

            raw_ratio = min(written / total_size, 0.99)
            scaled = progress_offset + raw_ratio * progress_scale
            if scaled - last_emitted >= 0.01:
                last_emitted = scaled
                self.operationProgress.emit(job_id, scaled)

        timer.timeout.connect(on_tick)
        proc.started.connect(timer.start)
        proc.finished.connect(timer.stop)
        proc.errorOccurred.connect(timer.stop)

    # -------------------------------------------------------------------------
    # 1. Key Generation & Inspection
    # -------------------------------------------------------------------------
    def generate_key_async(self, name: str, key_type: str, output_path: Path) -> None:
        if key_type.upper() != "PQ":
            self.errorOccurred.emit(
                "Only Post-Quantum (PQ) key generation is supported."
            )
            return

        keygen_bin = self._binary_path("age-keygen")
        if not keygen_bin:
            self.errorOccurred.emit("age-keygen binary not found in bin/ or PATH.")
            return

        output_path.parent.mkdir(parents=True, exist_ok=True)
        if output_path.exists():
            self.errorOccurred.emit(f"Key file already exists: {output_path.name}")
            return

        args = ["-o", str(output_path)]

        proc = self._create_process()
        settled = {"done": False}
        stdout_chunks: list[bytes] = []
        stderr_chunks: list[bytes] = []
        self._attach_pipe_readers(proc, stdout_chunks, stderr_chunks)

        def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            if isValid(proc):
                stdout_chunks.append(bytes(proc.readAllStandardOutput()))
                stderr_chunks.append(bytes(proc.readAllStandardError()))
            self._cleanup_process(proc)
            if not isValid(self):
                return

            stdout = b"".join(stdout_chunks).decode("utf-8", errors="ignore")
            stderr = b"".join(stderr_chunks).decode("utf-8", errors="ignore")

            if exit_code != 0:
                self.errorOccurred.emit(stderr.strip() or "age-keygen failed.")
                return

            pub_key = ""
            for line in (stderr + "" + stdout).splitlines():
                if "Public key:" in line:
                    pub_key = line.split("Public key:", 1)[1].strip()
                    break

            self.keyGenerated.emit(name, "PQ", pub_key, str(output_path), False)

        def on_error(err: QProcess.ProcessError) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            self._cleanup_process(proc)
            if isValid(self):
                self.errorOccurred.emit(self._format_process_error(err, "age-keygen"))

        proc.finished.connect(on_finished)
        proc.errorOccurred.connect(on_error)
        proc.start(keygen_bin, args)

    def extract_public_key_async(self, name: str, key_file: Path) -> None:
        if not key_file.is_file():
            self.errorOccurred.emit(f"Key file not found: {key_file.name}")
            return

        raw_text, read_err = _read_bounded_key_text(key_file)
        if read_err:
            self.errorOccurred.emit(read_err)
            return

        non_comment_lines = [
            line.strip()
            for line in raw_text.splitlines()
            if line.strip() and not line.strip().startswith("#")
        ]
        if not non_comment_lines:
            self.errorOccurred.emit("The selected key file is empty.")
            return

        first_line = non_comment_lines[0]

        if (
            "BEGIN OPENSSH PRIVATE KEY" in raw_text
            or "BEGIN RSA PRIVATE KEY" in raw_text
        ):
            self._extract_ssh_public_key(name, key_file)
            return

        if first_line.startswith(("ssh-ed25519 ", "ssh-rsa ")):
            self.errorOccurred.emit(
                "Deprecated SSH public keys cannot be imported. Import the private SSH keyfile if you need to decrypt legacy files."
            )
            return

        if first_line.lower().startswith("age1") and not first_line.upper().startswith(
            "AGE-SECRET-KEY-"
        ):
            if not is_pq_recipient(first_line):
                self.errorOccurred.emit(
                    "Only post-quantum public keys (age1pq1...) can be imported as recipients. Import a full private keyfile for legacy decryption."
                )
                return
            self.keyExtracted.emit(name, "PQ", first_line.lower(), str(key_file), True)
            return

        keygen_bin = self._binary_path("age-keygen")
        if not keygen_bin:
            self.errorOccurred.emit("age-keygen binary not found in bin/ or PATH.")
            return

        proc = self._create_process()
        settled = {"done": False}
        stdout_chunks: list[bytes] = []
        stderr_chunks: list[bytes] = []
        self._attach_pipe_readers(proc, stdout_chunks, stderr_chunks)

        def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            if isValid(proc):
                stdout_chunks.append(bytes(proc.readAllStandardOutput()))
                stderr_chunks.append(bytes(proc.readAllStandardError()))
            self._cleanup_process(proc)
            if not isValid(self):
                return

            stdout = b"".join(stdout_chunks).decode("utf-8", errors="ignore").strip()
            stderr = b"".join(stderr_chunks).decode("utf-8", errors="ignore").strip()

            if exit_code != 0 or not stdout:
                self.errorOccurred.emit(stderr or "Unsupported or invalid key file.")
                return

            pub_key = next(
                (
                    line.strip()
                    for line in stdout.splitlines()
                    if line.strip().lower().startswith("age1")
                ),
                stdout.splitlines()[0].strip(),
            )
            detected_type = "PQ" if is_pq_recipient(pub_key) else "X25519"
            self.keyExtracted.emit(name, detected_type, pub_key, str(key_file), False)

        def on_error(err: QProcess.ProcessError) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            self._cleanup_process(proc)
            if isValid(self):
                self.errorOccurred.emit(self._format_process_error(err, "age-keygen"))

        proc.finished.connect(on_finished)
        proc.errorOccurred.connect(on_error)
        proc.start(keygen_bin, ["-y", str(key_file)])

    def _extract_ssh_public_key(self, name: str, private_key_file: Path) -> None:
        sibling_pub = private_key_file.with_name(private_key_file.name + ".pub")
        if sibling_pub.is_file():
            pub_line = _read_first_non_empty_line(sibling_pub)
            if not pub_line:
                self.errorOccurred.emit(
                    f"Sibling public key file is empty: {sibling_pub.name}"
                )
                return
            if pub_line.startswith(("ssh-ed25519 ", "ssh-rsa ")):
                key_type = (
                    "SSH-Ed25519" if pub_line.startswith("ssh-ed25519") else "SSH-RSA"
                )
                self.keyExtracted.emit(
                    name, key_type, pub_line, str(private_key_file), False
                )
                return
            self.errorOccurred.emit(
                "Only SSH-Ed25519 and SSH-RSA keys are supported by age."
            )
            return

        ssh_keygen = shutil.which("ssh-keygen")
        if not ssh_keygen:
            self.errorOccurred.emit(
                "No .pub file found and ssh-keygen is not available."
            )
            return

        proc = self._create_process()
        settled = {"done": False}
        stdout_chunks: list[bytes] = []
        stderr_chunks: list[bytes] = []
        self._attach_pipe_readers(proc, stdout_chunks, stderr_chunks)

        def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            if isValid(proc):
                stdout_chunks.append(bytes(proc.readAllStandardOutput()))
                stderr_chunks.append(bytes(proc.readAllStandardError()))
            self._cleanup_process(proc)
            if not isValid(self):
                return

            stdout = b"".join(stdout_chunks).decode("utf-8", errors="ignore").strip()
            stderr = b"".join(stderr_chunks).decode("utf-8", errors="ignore").strip()

            if exit_code != 0 or not stdout:
                self.errorOccurred.emit(stderr or "Could not extract SSH public key.")
                return

            pub_line = stdout.splitlines()[0].strip()
            if pub_line.startswith(("ssh-ed25519 ", "ssh-rsa ")):
                key_type = (
                    "SSH-Ed25519" if pub_line.startswith("ssh-ed25519") else "SSH-RSA"
                )
                self.keyExtracted.emit(
                    name, key_type, pub_line, str(private_key_file), False
                )
            else:
                self.errorOccurred.emit(
                    "Only SSH-Ed25519 and SSH-RSA keys are supported by age."
                )

        def on_error(err: QProcess.ProcessError) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            self._cleanup_process(proc)
            if isValid(self):
                self.errorOccurred.emit(self._format_process_error(err, "ssh-keygen"))

        proc.finished.connect(on_finished)
        proc.errorOccurred.connect(on_error)
        proc.start(ssh_keygen, ["-y", "-f", str(private_key_file)])

    # -------------------------------------------------------------------------
    # 2. File Classification via `age-inspect --json`
    # -------------------------------------------------------------------------
    def inspect_file_async(self, target_file: Path) -> None:
        inspect_bin = self._binary_path("age-inspect")
        if not inspect_bin:
            self.errorOccurred.emit("age-inspect binary not found in bin/ or PATH.")
            return

        proc = self._create_process()
        settled = {"done": False}
        stdout_chunks: list[bytes] = []
        self._attach_pipe_readers(proc, stdout_chunks=stdout_chunks)

        def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            if isValid(proc):
                stdout_chunks.append(bytes(proc.readAllStandardOutput()))
            self._cleanup_process(proc)
            if not isValid(self):
                return

            stdout = b"".join(stdout_chunks).decode("utf-8", errors="ignore").strip()

            if exit_code != 0 or not stdout:
                self.fileInspectionResult.emit(
                    str(target_file), "unencrypted", "Plain file", []
                )
                return

            try:
                metadata = json.loads(stdout)
                self.fileInspected.emit(str(target_file), metadata)
            except json.JSONDecodeError:
                self.fileInspectionResult.emit(
                    str(target_file), "unencrypted", "Plain file", []
                )
                return

            stanzas = metadata.get("stanza_types") or []
            if not stanzas and isinstance(metadata.get("recipients"), list):
                stanzas = [
                    r.get("type", "")
                    for r in metadata["recipients"]
                    if isinstance(r, dict) and r.get("type")
                ]

            stanzas_lower = [s.lower() for s in stanzas]
            if "scrypt" in stanzas_lower:
                self.fileInspectionResult.emit(
                    str(target_file),
                    "encrypted_password",
                    "Passphrase protected",
                    stanzas,
                )
            else:
                is_pq_stanza = any("mlkem" in s or "pq" in s for s in stanzas_lower)
                kind_label = "PQ Key" if is_pq_stanza else "Legacy Key"
                self.fileInspectionResult.emit(
                    str(target_file),
                    "encrypted_key",
                    kind_label,
                    stanzas,
                )

        def on_error(err: QProcess.ProcessError) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            self._cleanup_process(proc)
            if isValid(self):
                self.errorOccurred.emit(self._format_process_error(err, "age-inspect"))

        proc.finished.connect(on_finished)
        proc.errorOccurred.connect(on_error)
        proc.start(inspect_bin, ["--json", str(target_file)])

    # -------------------------------------------------------------------------
    # 3. Single & Batch (.tar.age) Encryption
    # -------------------------------------------------------------------------
    def _build_encrypt_args(
        self,
        output_path: Path,
        mode: str,
        recipient_strings: list[str] | None = None,
    ) -> tuple[list[str], dict[str, str] | None, str]:
        """Validate binaries & return (cli_args, extra_env, error_msg)."""
        if mode in ("password", "passphrase"):
            if not self._binary_path("age-plugin-batchpass"):
                return (
                    [],
                    None,
                    "age-plugin-batchpass binary not found in bin/ or PATH.",
                )
            return ["-e", "-j", "batchpass", "-o", str(output_path)], None, ""

        args = ["-e", "-o", str(output_path)]
        seen_recipients: set[str] = set()
        for pub in recipient_strings or []:
            clean = pub.strip()
            if not clean:
                continue
            if not is_pq_recipient(clean):
                return (
                    [],
                    None,
                    "Only post-quantum recipients (age1pq1...) can be used for encryption.",
                )
            norm = clean.lower()
            if norm not in seen_recipients:
                seen_recipients.add(norm)
                args.extend(["-r", clean])

        if len(args) <= 3:
            return [], None, "Select at least one post-quantum key from Key Manager."
        return args, None, ""

    def encrypt_single_async(
        self,
        job_id: str,
        source_path: Path,
        mode: str,
        passphrase: str = "",
        recipient_strings: list[str] | None = None,
    ) -> None:
        age_bin = self._binary_path("age")
        if not age_bin:
            self.encryptFinished.emit(
                job_id, False, "", "age binary not found in bin/ or PATH."
            )
            return

        if not source_path.is_file():
            self.encryptFinished.emit(
                job_id, False, "", f"Source file not found: {source_path.name}"
            )
            return

        out_path = make_non_destructive_path(
            source_path.with_name(source_path.name + ".age")
        )
        args, _, build_err = self._build_encrypt_args(out_path, mode, recipient_strings)
        if build_err:
            self.encryptFinished.emit(job_id, False, "", build_err)
            return

        args.append(str(source_path.resolve()))

        extra_env = (
            {"AGE_PASSPHRASE": passphrase}
            if mode in ("password", "passphrase")
            else None
        )
        proc = self._create_process(extra_env=extra_env)
        self._track_output_progress(proc, source_path, out_path, job_id)

        settled = {"done": False}
        stderr_chunks: list[bytes] = []
        self._attach_pipe_readers(proc, stderr_chunks=stderr_chunks)

        def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            if isValid(proc):
                stderr_chunks.append(bytes(proc.readAllStandardError()))
            self._cleanup_process(proc)

            stderr = b"".join(stderr_chunks).decode("utf-8", errors="ignore").strip()
            if exit_code != 0:
                if out_path.exists():
                    out_path.unlink(missing_ok=True)
                if isValid(self):
                    self.encryptFinished.emit(
                        job_id, False, "", stderr or "Encryption failed."
                    )
                return
            if isValid(self):
                self.operationProgress.emit(job_id, 1.0)
                self.encryptFinished.emit(job_id, True, str(out_path), "")

        def on_error(proc_err: QProcess.ProcessError) -> None:
            if proc_err != QProcess.ProcessError.FailedToStart:
                return
            if settled["done"]:
                return
            settled["done"] = True
            self._cleanup_process(proc)
            if out_path.exists():
                out_path.unlink(missing_ok=True)
            if isValid(self):
                self.encryptFinished.emit(
                    job_id, False, "", self._format_process_error(proc_err, "age")
                )

        proc.finished.connect(on_finished)
        proc.errorOccurred.connect(on_error)
        proc.start(age_bin, args)

    def encrypt_batch_tar_async(
        self,
        job_id: str,
        source_paths: list[Path],
        archive_stem: str,
        mode: str,
        passphrase: str = "",
        recipient_strings: list[str] | None = None,
    ) -> None:
        """Archive multiple files off-thread and encrypt directly into a non-destructive .tar.age."""
        age_bin = self._binary_path("age")
        if not age_bin:
            self.encryptFinished.emit(
                job_id, False, "", "age binary not found in bin/ or PATH."
            )
            return

        valid_files = [p for p in source_paths if p.is_file()]
        if not valid_files:
            self.encryptFinished.emit(
                job_id, False, "", "No valid files available to archive."
            )
            return

        base_dir = valid_files[0].parent
        clean_stem = (
            (archive_stem.strip() or "archive")
            .removesuffix(".tar.age")
            .removesuffix(".age")
            .removesuffix(".tar")
        )
        safe_job_tag = re.sub(r"[^A-Za-z0-9_-]", "", job_id) or "job"
        temp_tar = make_non_destructive_path(
            base_dir / f".{clean_stem}.{safe_job_tag}.tmp.tar"
        )
        out_path = make_non_destructive_path(base_dir / f"{clean_stem}.tar.age")

        args, _, build_err = self._build_encrypt_args(out_path, mode, recipient_strings)
        if build_err:
            self.encryptFinished.emit(job_id, False, "", build_err)
            return

        args.append(str(temp_tar.resolve()))

        def on_tar_ready(tar_ok: bool, tar_err: str) -> None:
            if not isValid(self):
                temp_tar.unlink(missing_ok=True)
                return
            if not tar_ok:
                temp_tar.unlink(missing_ok=True)
                self.encryptFinished.emit(job_id, False, "", tar_err)
                return

            extra_env = (
                {"AGE_PASSPHRASE": passphrase}
                if mode in ("password", "passphrase")
                else None
            )
            proc = self._create_process(extra_env=extra_env)
            self._track_output_progress(
                proc,
                temp_tar,
                out_path,
                job_id,
                progress_offset=0.5,
                progress_scale=0.5,
            )

            settled = {"done": False}
            stderr_chunks: list[bytes] = []
            self._attach_pipe_readers(proc, stderr_chunks=stderr_chunks)

            def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
                if settled["done"]:
                    return
                settled["done"] = True
                if isValid(proc):
                    stderr_chunks.append(bytes(proc.readAllStandardError()))
                self._cleanup_process(proc)
                temp_tar.unlink(missing_ok=True)

                stderr = (
                    b"".join(stderr_chunks).decode("utf-8", errors="ignore").strip()
                )
                if exit_code != 0:
                    if out_path.exists():
                        out_path.unlink(missing_ok=True)
                    if isValid(self):
                        self.encryptFinished.emit(
                            job_id,
                            False,
                            "",
                            stderr or "Batch .tar.age encryption failed.",
                        )
                    return
                if isValid(self):
                    self.operationProgress.emit(job_id, 1.0)
                    self.encryptFinished.emit(job_id, True, str(out_path), "")

            def on_error(proc_err: QProcess.ProcessError) -> None:
                if proc_err != QProcess.ProcessError.FailedToStart:
                    return
                if settled["done"]:
                    return
                settled["done"] = True
                self._cleanup_process(proc)
                temp_tar.unlink(missing_ok=True)
                if out_path.exists():
                    out_path.unlink(missing_ok=True)
                if isValid(self):
                    self.encryptFinished.emit(
                        job_id,
                        False,
                        "",
                        self._format_process_error(proc_err, "age"),
                    )

            proc.finished.connect(on_finished)
            proc.errorOccurred.connect(on_error)
            proc.start(age_bin, args)

        signals = _TarWorkerSignals(self)
        self._active_worker_signals.append(signals)
        worker = _TarArchiveWorker(job_id, valid_files, temp_tar, signals)

        def handle_worker_finished(_w_job_id: str, ok: bool, w_err: str) -> None:
            if signals in self._active_worker_signals:
                self._active_worker_signals.remove(signals)
            if isValid(signals):
                signals.deleteLater()
            on_tar_ready(ok, w_err)

        signals.progress.connect(self.operationProgress)
        signals.finished.connect(handle_worker_finished)
        QThreadPool.globalInstance().start(worker)

    # -------------------------------------------------------------------------
    # 4. Single-File Non-Destructive Decryption
    # -------------------------------------------------------------------------
    def _default_decrypted_target(self, encrypted_path: Path) -> Path:
        name = encrypted_path.name
        if name.lower().endswith(".age") and len(name) > 4:
            stripped = re.sub(r"\s+\(\d+\)$", "", name[:-4])
        else:
            stripped = f"{name}.decrypted"
        return make_non_destructive_path(encrypted_path.with_name(stripped))

    def decrypt_with_password_async(
        self, job_id: str, encrypted_path: Path, passphrase: str
    ) -> None:
        age_bin = self._binary_path("age")
        if not age_bin:
            self.decryptFinished.emit(
                job_id, False, "", "age binary not found in bin/ or PATH."
            )
            return

        if not self._binary_path("age-plugin-batchpass"):
            self.decryptFinished.emit(
                job_id,
                False,
                "",
                "age-plugin-batchpass binary not found in bin/ or PATH.",
            )
            return

        if not encrypted_path.is_file():
            self.decryptFinished.emit(
                job_id, False, "", f"File not found: {encrypted_path.name}"
            )
            return

        out_path = self._default_decrypted_target(encrypted_path)
        args = [
            "-d",
            "-j",
            "batchpass",
            "-o",
            str(out_path),
            str(encrypted_path.resolve()),
        ]
        proc = self._create_process(extra_env={"AGE_PASSPHRASE": passphrase})
        self._track_output_progress(proc, encrypted_path, out_path, job_id)

        settled = {"done": False}
        stderr_chunks: list[bytes] = []
        self._attach_pipe_readers(proc, stderr_chunks=stderr_chunks)

        def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            if isValid(proc):
                stderr_chunks.append(bytes(proc.readAllStandardError()))
            self._cleanup_process(proc)

            stderr = b"".join(stderr_chunks).decode("utf-8", errors="ignore").strip()
            if exit_code != 0:
                if out_path.exists():
                    out_path.unlink(missing_ok=True)
                if isValid(self):
                    self.decryptFinished.emit(
                        job_id,
                        False,
                        "",
                        stderr
                        or "Decryption failed (wrong passphrase or corrupted file).",
                    )
                return
            if isValid(self):
                self.operationProgress.emit(job_id, 1.0)
                self.decryptFinished.emit(job_id, True, str(out_path), "")

        def on_error(proc_err: QProcess.ProcessError) -> None:
            if proc_err != QProcess.ProcessError.FailedToStart:
                return
            if settled["done"]:
                return
            settled["done"] = True
            self._cleanup_process(proc)
            if out_path.exists():
                out_path.unlink(missing_ok=True)
            if isValid(self):
                self.decryptFinished.emit(
                    job_id, False, "", self._format_process_error(proc_err, "age")
                )

        proc.finished.connect(on_finished)
        proc.errorOccurred.connect(on_error)
        proc.start(age_bin, args)

    def decrypt_with_keys_async(
        self, job_id: str, encrypted_path: Path, identity_paths: list[str]
    ) -> None:
        age_bin = self._binary_path("age")
        if not age_bin:
            self.decryptFinished.emit(
                job_id, False, "", "age binary not found in bin/ or PATH."
            )
            return

        if not encrypted_path.is_file():
            self.decryptFinished.emit(
                job_id, False, "", f"File not found: {encrypted_path.name}"
            )
            return

        valid_identities: list[str] = []
        last_validation_err = ""
        for raw_p in identity_paths:
            clean_p = raw_p.strip()
            if not clean_p:
                continue
            ident_path = Path(clean_p)
            if not ident_path.is_file():
                continue
            _, read_err = _read_bounded_key_text(ident_path)
            if read_err:
                last_validation_err = read_err
                continue
            valid_identities.append(clean_p)

        if not valid_identities:
            self.decryptFinished.emit(
                job_id,
                False,
                "",
                last_validation_err
                or "No valid private keyfile found on disk for decryption.",
            )
            return

        out_path = self._default_decrypted_target(encrypted_path)
        args = ["-d"]
        for ident in valid_identities:
            args.extend(["-i", ident])
        args.extend(["-o", str(out_path), str(encrypted_path.resolve())])

        proc = self._create_process()
        self._track_output_progress(proc, encrypted_path, out_path, job_id)

        settled = {"done": False}
        stderr_chunks: list[bytes] = []
        self._attach_pipe_readers(proc, stderr_chunks=stderr_chunks)

        def on_finished(exit_code: int, _status: QProcess.ExitStatus) -> None:
            if settled["done"]:
                return
            settled["done"] = True
            if isValid(proc):
                stderr_chunks.append(bytes(proc.readAllStandardError()))
            self._cleanup_process(proc)

            stderr = b"".join(stderr_chunks).decode("utf-8", errors="ignore").strip()
            if exit_code != 0:
                if out_path.exists():
                    out_path.unlink(missing_ok=True)
                if isValid(self):
                    self.decryptFinished.emit(
                        job_id,
                        False,
                        "",
                        stderr
                        or "None of the provided keys matched this encrypted file.",
                    )
                return
            if isValid(self):
                self.operationProgress.emit(job_id, 1.0)
                self.decryptFinished.emit(job_id, True, str(out_path), "")

        def on_error(proc_err: QProcess.ProcessError) -> None:
            if proc_err != QProcess.ProcessError.FailedToStart:
                return
            if settled["done"]:
                return
            settled["done"] = True
            self._cleanup_process(proc)
            if out_path.exists():
                out_path.unlink(missing_ok=True)
            if isValid(self):
                self.decryptFinished.emit(
                    job_id, False, "", self._format_process_error(proc_err, "age")
                )

        proc.finished.connect(on_finished)
        proc.errorOccurred.connect(on_error)
        proc.start(age_bin, args)
