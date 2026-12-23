import os
from pathlib import Path
from typing import Any

from PySide6.QtCore import (
    Property,
    QAbstractListModel,
    QByteArray,
    QModelIndex,
    Qt,
    QUrl,
    Signal,
    Slot,
)
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QmlElement, QmlSingleton

from database.db import KeyRepository
from services.age_service import AgeService
from utils.password_gen import generate_pq_passphrase

QML_IMPORT_NAME = "QuantEnc.Models"
QML_IMPORT_MAJOR_VERSION = 1


@QmlElement
@QmlSingleton
class FileListModel(QAbstractListModel):
    NameRole = Qt.UserRole + 1
    FullPathRole = Qt.UserRole + 2
    CategoryRole = (
        Qt.UserRole + 3
    )  # "pending" | "unencrypted" | "encrypted_password" | "encrypted_key"
    StatusRole = (
        Qt.UserRole + 4
    )  # "ready" | "inspecting" | "processing" | "done" | "error"
    StatusMessageRole = Qt.UserRole + 5
    ProgressRole = Qt.UserRole + 6  # float 0.0 -> 1.0
    SectionRole = (
        Qt.UserRole + 7
    )  # "encrypted" | "unencrypted" (stays fixed after done)
    EncryptionKindRole = Qt.UserRole + 8  # "pq" | "legacy" | "passphrase" | ""

    countChanged = Signal()
    inspectingChanged = Signal()
    processingChanged = Signal()
    inProcessViewChanged = Signal()
    inspectionCompleted = Signal()
    fileNotice = Signal(str, str, bool)  # title, message, isError

    def __init__(self, parent=None):
        super().__init__(parent)
        self._items: list[dict[str, Any]] = []
        self._age = AgeService(parent=self)
        self._repo = KeyRepository()

        self._inspecting: bool = False
        self._pending_inspections: int = 0
        self._processing: bool = False
        self._in_process_view: bool = False

        self._encrypt_queue: list[dict[str, Any]] = []
        self._batch_tar_paths: list[str] = []

        self._age.fileInspectionResult.connect(self._on_file_classified)
        self._age.operationProgress.connect(self._on_operation_progress)
        self._age.encryptFinished.connect(self._on_encrypt_finished)
        self._age.decryptFinished.connect(self._on_decrypt_finished)

    # --- QAbstractListModel Interface ---

    def rowCount(self, parent: QModelIndex | None = None) -> int:
        if parent is not None and parent.isValid():
            return 0
        return len(self._items)

    def data(self, index: QModelIndex, role: int = Qt.DisplayRole):
        if not index.isValid() or not (0 <= index.row() < len(self._items)):
            return None

        item = self._items[index.row()]
        if role == self.NameRole:
            return item["name"]
        if role == self.FullPathRole:
            return item["fullPath"]
        if role == self.CategoryRole:
            return item["category"]
        if role == self.StatusRole:
            return item["status"]
        if role == self.StatusMessageRole:
            return item["statusMessage"]
        if role == self.ProgressRole:
            return item["progress"]
        if role == self.SectionRole:
            return item["section"]
        if role == self.EncryptionKindRole:
            return item["encryptionKind"]
        return None

    def roleNames(self) -> dict[int, QByteArray]:
        return {
            self.NameRole: QByteArray(b"name"),
            self.FullPathRole: QByteArray(b"fullPath"),
            self.CategoryRole: QByteArray(b"category"),
            self.StatusRole: QByteArray(b"status"),
            self.StatusMessageRole: QByteArray(b"statusMessage"),
            self.ProgressRole: QByteArray(b"progress"),
            self.SectionRole: QByteArray(b"section"),
            self.EncryptionKindRole: QByteArray(b"encryptionKind"),
        }

    # --- Reactive Properties ---

    @Property(int, notify=countChanged)
    def count(self) -> int:
        return len(self._items)

    @Property(int, notify=countChanged)
    def unencryptedSectionCount(self) -> int:
        return sum(1 for item in self._items if item["section"] == "unencrypted")

    @Property(int, notify=countChanged)
    def encryptedSectionCount(self) -> int:
        return sum(1 for item in self._items if item["section"] == "encrypted")

    @Property(int, notify=countChanged)
    def unencryptedCount(self) -> int:
        return sum(
            1
            for item in self._items
            if item["category"] == "unencrypted" and item["status"] != "done"
        )

    @Property(int, notify=countChanged)
    def encryptedCount(self) -> int:
        return sum(
            1
            for item in self._items
            if item["category"] in ("encrypted_password", "encrypted_key")
            and item["status"] != "done"
        )

    @Property(bool, notify=inspectingChanged)
    def isInspecting(self) -> bool:
        return self._inspecting

    @Property(bool, notify=processingChanged)
    def isProcessing(self) -> bool:
        return self._processing

    @Property(bool, notify=inProcessViewChanged)
    def inProcessView(self) -> bool:
        return self._in_process_view

    # --- Helpers ---

    @Slot(str, result=str)
    def urlToLocalPath(self, raw_url: str) -> str:
        url = QUrl(raw_url)
        path = url.toLocalFile() if url.isLocalFile() else raw_url
        return os.path.normpath(path) if path else ""

    @Slot(bool, result=str)
    def generatePassphrase(self, word_mode: bool = False) -> str:
        return generate_pq_passphrase(word_mode=word_mode)

    @Slot(str)
    def copyToClipboard(self, text: str) -> None:
        if not text:
            return
        clipboard = QGuiApplication.clipboard()
        if clipboard is not None:
            clipboard.setText(text)

    def _find_row(self, full_path: str) -> int:
        target = os.path.normpath(full_path).lower()
        for idx, item in enumerate(self._items):
            if os.path.normpath(item["fullPath"]).lower() == target:
                return idx
        return -1

    def _update_row(
        self,
        row: int,
        *,
        name: str | None = None,
        full_path: str | None = None,
        category: str | None = None,
        section: str | None = None,
        encryption_kind: str | None = None,
        status: str | None = None,
        status_message: str | None = None,
        progress: float | None = None,
    ) -> None:
        if not (0 <= row < len(self._items)):
            return
        roles: list[int] = []
        item = self._items[row]
        if name is not None and item["name"] != name:
            item["name"] = name
            roles.append(self.NameRole)
        if full_path is not None and item["fullPath"] != full_path:
            item["fullPath"] = full_path
            roles.append(self.FullPathRole)
        if category is not None and item["category"] != category:
            item["category"] = category
            roles.append(self.CategoryRole)
        if section is not None and item["section"] != section:
            item["section"] = section
            roles.append(self.SectionRole)
        if encryption_kind is not None and item["encryptionKind"] != encryption_kind:
            item["encryptionKind"] = encryption_kind
            roles.append(self.EncryptionKindRole)
        if status is not None and item["status"] != status:
            item["status"] = status
            roles.append(self.StatusRole)
        if status_message is not None and item["statusMessage"] != status_message:
            item["statusMessage"] = status_message
            roles.append(self.StatusMessageRole)
        if progress is not None:
            clamped = max(0.0, min(1.0, float(progress)))
            if abs(item["progress"] - clamped) >= 0.005 or clamped in (0.0, 1.0):
                item["progress"] = clamped
                roles.append(self.ProgressRole)
        if roles:
            idx = self.index(row, 0)
            self.dataChanged.emit(idx, idx, roles)
            if any(
                r in roles
                for r in (self.CategoryRole, self.SectionRole, self.StatusRole)
            ):
                self.countChanged.emit()

    # --- Strict File-Only Ingestion ---

    @Slot("QVariantList")
    def addUrls(self, urls: list[Any]) -> None:
        if self._inspecting or self._processing:
            return

        rejected_folders: list[str] = []
        added_any = False

        for raw_url in urls:
            raw_str = raw_url.toString() if isinstance(raw_url, QUrl) else str(raw_url)
            path = self.urlToLocalPath(raw_str)
            if not path:
                continue

            path_obj = Path(path)
            if path_obj.is_dir() or not path_obj.is_file():
                rejected_folders.append(path_obj.name or path)
                continue

            if self._find_row(path) != -1:
                continue

            is_age_ext = path_obj.suffix.lower() == ".age"
            row = len(self._items)
            self.beginInsertRows(QModelIndex(), row, row)
            self._items.append(
                {
                    "name": path_obj.name,
                    "fullPath": str(path_obj),
                    "category": "pending",
                    "section": "encrypted" if is_age_ext else "unencrypted",
                    "encryptionKind": "",
                    "status": "inspecting",
                    "statusMessage": "Checking file header...",
                    "progress": 0.0,
                }
            )
            self.endInsertRows()
            self._age.inspect_file_async(path_obj)
            added_any = True

        if added_any:
            self.countChanged.emit()

        if rejected_folders:
            sample = ", ".join(rejected_folders[:3])
            extra = (
                f" (+{len(rejected_folders) - 3} more)"
                if len(rejected_folders) > 3
                else ""
            )
            self.fileNotice.emit(
                "Folders Not Supported",
                f"Only individual files are accepted. Skipped: {sample}{extra}",
                True,
            )

    @Slot(str)
    def removeByPath(self, full_path: str) -> None:
        row = self._find_row(full_path)
        if row != -1:
            self.remove(row)

    @Slot(int)
    def remove(self, index: int) -> None:
        if self._inspecting or self._processing:
            return
        if not (0 <= index < len(self._items)):
            return
        self.beginRemoveRows(QModelIndex(), index, index)
        self._items.pop(index)
        self.endRemoveRows()
        self.countChanged.emit()
        if not self._items and self._in_process_view:
            self._in_process_view = False
            self.inProcessViewChanged.emit()

    @Slot()
    def clear(self) -> None:
        if self._inspecting or self._processing:
            return
        if not self._items:
            return
        self.beginResetModel()
        self._items.clear()
        self.endResetModel()
        self.countChanged.emit()
        if self._in_process_view:
            self._in_process_view = False
            self.inProcessViewChanged.emit()

    @Slot()
    def returnToSelection(self) -> None:
        if self._inspecting or self._processing:
            return
        if self._in_process_view:
            self._in_process_view = False
            self.inProcessViewChanged.emit()

    # --- Step 1: Backend Inspection of Queued Files ---

    @Slot()
    def inspectAll(self) -> None:
        if not self._items or self._inspecting or self._processing:
            return

        self._in_process_view = True
        self.inProcessViewChanged.emit()

        already_running = sum(
            1 for item in self._items if item["status"] == "inspecting"
        )
        to_inspect = [
            (row, item)
            for row, item in enumerate(self._items)
            if item["status"] != "inspecting"
        ]

        self._inspecting = True
        self.inspectingChanged.emit()
        self._pending_inspections = already_running + len(to_inspect)

        for row, item in to_inspect:
            self._update_row(
                row,
                category="pending",
                status="inspecting",
                status_message="Checking file header...",
                progress=0.0,
            )
            self._age.inspect_file_async(Path(item["fullPath"]))

    def _on_file_classified(
        self, file_path: str, state: str, detail: str, stanzas: list
    ) -> None:
        row = self._find_row(file_path)
        if row != -1:
            is_enc = state in ("encrypted_password", "encrypted_key")
            stanzas_lower = [str(s).lower() for s in (stanzas or [])]
            if state == "encrypted_password":
                enc_kind = "passphrase"
            elif state == "encrypted_key":
                enc_kind = (
                    "pq"
                    if any("mlkem" in s or "pq" in s for s in stanzas_lower)
                    else "legacy"
                )
            else:
                enc_kind = ""

            self._update_row(
                row,
                category=state,
                section="encrypted" if is_enc else "unencrypted",
                encryption_kind=enc_kind,
                status="ready",
                status_message=detail,
                progress=0.0,
            )

        if self._pending_inspections > 0:
            self._pending_inspections -= 1
            if self._pending_inspections == 0:
                self._inspecting = False
                self.inspectingChanged.emit()
                self.countChanged.emit()
                self.inspectionCompleted.emit()

    # --- Step 2A: Encrypt Unencrypted Files ---

    @Slot(bool, str, "QVariantList", str, str)
    def encryptUnencrypted(
        self,
        as_tar: bool,
        method: str,  # "key" | "passphrase"
        stored_public_keys: list[str],
        passphrase: str,
        archive_name: str = "",
    ) -> None:
        if self._processing or self._inspecting:
            return

        targets = [
            item
            for item in self._items
            if item["category"] == "unencrypted" and item["status"] != "done"
        ]
        if not targets:
            self.fileNotice.emit(
                "Nothing to Encrypt",
                "All unencrypted files in the list are already processed.",
                True,
            )
            return

        recipient_strings = [
            s.strip() for s in (stored_public_keys or []) if str(s).strip()
        ]

        if method == "key":
            if not recipient_strings:
                self.fileNotice.emit(
                    "Key Required",
                    "Select at least one post-quantum key from your Key Manager.",
                    True,
                )
                return
        elif method == "passphrase":
            if not passphrase:
                self.fileNotice.emit(
                    "Passphrase Required",
                    "Enter a passphrase to encrypt the files.",
                    True,
                )
                return
        else:
            return

        self._processing = True
        self.processingChanged.emit()

        if as_tar:
            source_paths: list[Path] = []
            self._batch_tar_paths = []
            for item in targets:
                row = self._find_row(item["fullPath"])
                self._update_row(
                    row,
                    status="processing",
                    status_message="Archiving & encrypting...",
                    progress=0.0,
                )
                source_paths.append(Path(item["fullPath"]))
                self._batch_tar_paths.append(item["fullPath"])

            stem = archive_name.strip() or Path(targets[0]["fullPath"]).stem
            self._age.encrypt_batch_tar_async(
                job_id="__batch_tar__",
                source_paths=source_paths,
                archive_stem=stem,
                mode=method,
                passphrase=passphrase if method == "passphrase" else "",
                recipient_strings=recipient_strings if method == "key" else None,
            )
        else:
            self._batch_tar_paths = []
            self._encrypt_queue = [
                {
                    "path": item["fullPath"],
                    "method": method,
                    "recipient_strings": recipient_strings,
                    "passphrase": passphrase,
                }
                for item in targets
            ]
            self._start_next_encrypt()

    def _start_next_encrypt(self) -> None:
        if not self._encrypt_queue:
            self._processing = False
            self.processingChanged.emit()
            return

        task = self._encrypt_queue.pop(0)
        file_path = task["path"]

        row = self._find_row(file_path)
        self._update_row(
            row,
            status="processing",
            status_message="Encrypting...",
            progress=0.0,
        )

        method = task["method"]
        self._age.encrypt_single_async(
            job_id=file_path,
            source_path=Path(file_path),
            mode=method,
            passphrase=task["passphrase"] if method == "passphrase" else "",
            recipient_strings=task["recipient_strings"] if method == "key" else None,
        )

    # --- Step 2B: Decrypt Encrypted Files (Strictly One by One) ---

    @Slot(str, str)
    def decryptWithPassword(self, file_path: str, passphrase: str) -> None:
        if self._processing or self._inspecting:
            return
        if not passphrase:
            self.fileNotice.emit(
                "Passphrase Required",
                "Enter the passphrase used to encrypt this file.",
                True,
            )
            return

        row = self._find_row(file_path)
        if row == -1:
            return

        self._processing = True
        self.processingChanged.emit()
        self._update_row(
            row,
            status="processing",
            status_message="Decrypting...",
            progress=0.0,
        )

        self._age.decrypt_with_password_async(file_path, Path(file_path), passphrase)

    @Slot(str, str, str)
    def decryptWithKey(
        self,
        file_path: str,
        key_mode: str,  # "all_stored" | "url"
        key_file_url: str = "",
    ) -> None:
        if self._processing or self._inspecting:
            return

        row = self._find_row(file_path)
        if row == -1:
            return

        identity_paths: list[str] = []
        if key_mode == "all_stored":
            for k in self._repo.fetch_all():
                if not k.get("isRecipient", False):
                    loc = Path(k["location"])
                    if loc.is_file():
                        identity_paths.append(str(loc))
            if not identity_paths:
                self.fileNotice.emit(
                    "No Full Keys Available",
                    "No full identity keys with valid files on disk were found in your Key Manager.",
                    True,
                )
                return
        elif key_mode == "url":
            local_key = self.urlToLocalPath(key_file_url)
            if not local_key or not Path(local_key).is_file():
                self.fileNotice.emit(
                    "Invalid Keyfile",
                    "Please choose an existing private key file.",
                    True,
                )
                return
            identity_paths = [local_key]
        else:
            return

        self._processing = True
        self.processingChanged.emit()
        self._update_row(
            row,
            status="processing",
            status_message="Decrypting...",
            progress=0.0,
        )

        self._age.decrypt_with_keys_async(file_path, Path(file_path), identity_paths)

    # --- Progress & Completion Callbacks ---

    def _on_operation_progress(self, job_id: str, progress: float) -> None:
        if job_id == "__batch_tar__":
            for sp in self._batch_tar_paths:
                row = self._find_row(sp)
                if row != -1:
                    self._update_row(row, progress=progress)
            return

        row = self._find_row(job_id)
        if row != -1:
            self._update_row(row, progress=progress)

    def _on_encrypt_finished(
        self,
        job_id: str,
        success: bool,
        output_path: str,
        error_message: str,
    ) -> None:
        out_obj = Path(output_path) if output_path else None
        out_name = out_obj.name if out_obj else ""

        if job_id == "__batch_tar__":
            if success and out_obj:
                # Collapse all bundled source rows into a single row representing the .tar.age archive
                matched_rows = sorted(
                    [
                        r
                        for sp in self._batch_tar_paths
                        if (r := self._find_row(sp)) != -1
                    ]
                )
                if matched_rows:
                    first_row = matched_rows[0]
                    for r in reversed(matched_rows[1:]):
                        self.beginRemoveRows(QModelIndex(), r, r)
                        self._items.pop(r)
                        self.endRemoveRows()

                    self._update_row(
                        first_row,
                        name=out_name,
                        full_path=str(out_obj),
                        status="done",
                        status_message="Encrypted archive",
                        progress=1.0,
                    )
                    self.countChanged.emit()
            else:
                for sp in self._batch_tar_paths:
                    row = self._find_row(sp)
                    if row != -1:
                        self._update_row(
                            row,
                            status="error",
                            status_message=error_message
                            or "Archive encryption failed.",
                            progress=0.0,
                        )
            self._batch_tar_paths = []
            self._processing = False
            self.processingChanged.emit()
            return

        row = self._find_row(job_id)
        if row != -1:
            if success and out_obj:
                self._update_row(
                    row,
                    name=out_name,
                    full_path=str(out_obj),
                    status="done",
                    status_message="Encrypted",
                    progress=1.0,
                )
            else:
                self._update_row(
                    row,
                    status="error",
                    status_message=error_message or "Encryption failed.",
                    progress=0.0,
                )

        if self._encrypt_queue:
            self._start_next_encrypt()
        else:
            self._processing = False
            self.processingChanged.emit()

    def _on_decrypt_finished(
        self,
        job_id: str,
        success: bool,
        output_path: str,
        error_message: str,
    ) -> None:
        out_obj = Path(output_path) if output_path else None
        out_name = out_obj.name if out_obj else ""
        row = self._find_row(job_id)
        if row != -1:
            if success and out_obj:
                self._update_row(
                    row,
                    name=out_name,
                    full_path=str(out_obj),
                    status="done",
                    status_message="Decrypted",
                    progress=1.0,
                )
            else:
                self._update_row(
                    row,
                    status="error",
                    status_message=error_message or "Decryption failed.",
                    progress=0.0,
                )

        self._processing = False
        self.processingChanged.emit()
