import io
from pathlib import Path

import segno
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

QML_IMPORT_NAME = "QuantEnc.Models"
QML_IMPORT_MAJOR_VERSION = 1


def normalize_public_key(pub_key: str) -> str:
    """Normalizes age & SSH recipient strings (strips trailing SSH comments)."""
    clean = pub_key.strip()
    if clean.startswith(("ssh-ed25519 ", "ssh-rsa ")):
        parts = clean.split()
        if len(parts) >= 2:
            return f"{parts[0]} {parts[1]}"
    return clean


@QmlElement
@QmlSingleton
class KeyListModel(QAbstractListModel):
    NameRole = Qt.UserRole + 1
    KeyTypeRole = Qt.UserRole + 2
    PublicKeyRole = Qt.UserRole + 3
    LocationRole = Qt.UserRole + 4
    IsAvailableRole = Qt.UserRole + 5
    IsRecipientRole = Qt.UserRole + 6
    IsPQRole = Qt.UserRole + 7

    countChanged = Signal()
    # title, message, isError (True = red error, False = blue/green info notice)
    keyNotice = Signal(str, str, bool)
    keyUpgraded = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._repo = KeyRepository()
        self._age = AgeService(parent=self)
        self._keys: list[dict] = self._repo.fetch_all()
        self._check_all_paths()

        # Wire async QProcess results from AgeService
        self._age.keyGenerated.connect(self._on_key_ready)
        self._age.keyExtracted.connect(self._on_key_ready)
        self._age.errorOccurred.connect(
            lambda msg: self.keyNotice.emit("Key Operation Failed", msg, True)
        )

    def _check_all_paths(self) -> None:
        for item in self._keys:
            item["isAvailable"] = Path(item["location"]).is_file()

    def _find_by_public_key(self, public_key: str) -> tuple[int, dict] | None:
        target = normalize_public_key(public_key)
        for idx, item in enumerate(self._keys):
            if normalize_public_key(item.get("publicKey", "")) == target:
                return idx, item
        return None

    @Property(int, notify=countChanged)
    def count(self) -> int:
        return len(self._keys)

    def rowCount(self, parent: QModelIndex | None = None) -> int:
        if parent.isValid():
            return 0
        return len(self._keys)

    def data(self, index: QModelIndex, role: int = Qt.DisplayRole):
        if not index.isValid() or not (0 <= index.row() < len(self._keys)):
            return None

        item = self._keys[index.row()]
        if role == self.NameRole:
            return item["name"]
        if role == self.KeyTypeRole:
            return item["keyType"]
        if role == self.PublicKeyRole:
            return item.get("publicKey", "")
        if role == self.LocationRole:
            return item["location"]
        if role == self.IsAvailableRole:
            return item.get("isAvailable", False)
        if role == self.IsRecipientRole:
            return item.get("isRecipient", False)
        if role == self.IsPQRole:
            return item.get("keyType", "").upper() == "PQ"
        return None

    def roleNames(self) -> dict[int, QByteArray]:
        return {
            self.NameRole: QByteArray(b"name"),
            self.KeyTypeRole: QByteArray(b"keyType"),
            self.PublicKeyRole: QByteArray(b"publicKey"),
            self.LocationRole: QByteArray(b"location"),
            self.IsAvailableRole: QByteArray(b"isAvailable"),
            self.IsRecipientRole: QByteArray(b"isRecipient"),
            self.IsPQRole: QByteArray(b"isPQ"),
        }

    @Slot()
    def refreshAvailability(self) -> None:
        if not self._keys:
            return
        self._check_all_paths()
        top_left = self.index(0, 0)
        bottom_right = self.index(len(self._keys) - 1, 0)
        self.dataChanged.emit(top_left, bottom_right, [self.IsAvailableRole])

    @Slot(str, str)
    def createKey(self, name: str, folder_path: str = "") -> None:
        clean_name = name.strip()
        if not clean_name:
            return

        folder = folder_path.strip() or str(Path.home() / ".config" / "age")
        safe_filename = clean_name.lower().replace(" ", "_") + ".key"
        full_location = Path(folder) / safe_filename

        self._age.generate_key_async(clean_name, "PQ", full_location)

    @Slot(str, str)
    def importKey(self, name: str, file_path: str) -> None:
        clean_name = name.strip()
        clean_path = file_path.strip()
        if not clean_name or not clean_path:
            return

        self._age.extract_public_key_async(clean_name, Path(clean_path))

    def _on_key_ready(
        self,
        name: str,
        key_type: str,
        public_key: str,
        file_path: str,
        is_recipient: bool,
    ) -> None:
        existing = self._find_by_public_key(public_key)

        if existing is not None:
            idx, item = existing
            # Upgrade Public-Only recipient to Full Keypair if private key was imported
            if item.get("isRecipient", False) and not is_recipient:
                self._repo.upgrade_to_identity(item["id"], name, file_path)
                item["name"] = name
                item["location"] = file_path
                item["isRecipient"] = False
                item["isAvailable"] = Path(file_path).is_file()

                model_idx = self.index(idx, 0)
                self.dataChanged.emit(
                    model_idx,
                    model_idx,
                    [
                        self.NameRole,
                        self.LocationRole,
                        self.IsRecipientRole,
                        self.IsAvailableRole,
                    ],
                )
                self.keyUpgraded.emit()
                self.keyNotice.emit(
                    "Key Upgraded to Full Identity",
                    f"Matched existing public key and upgraded '{name}' to a full decryption & encryption keypair.",
                    False,
                )
                return

            # Otherwise block duplicate key (whether file was moved, renamed, or exported as .pub)
            kind = "recipient key" if item.get("isRecipient") else "identity key"
            self.keyNotice.emit(
                "Duplicate Key Blocked",
                f"This cryptographic key is already registered as '{item['name']}' ({kind}).",
                True,
            )
            return

        new_item = self._repo.insert(
            name, key_type, public_key, file_path, is_recipient
        )
        new_item["isAvailable"] = Path(file_path).is_file()

        row = len(self._keys)
        self.beginInsertRows(QModelIndex(), row, row)
        self._keys.append(new_item)
        self.endInsertRows()
        self.countChanged.emit()

    @Slot(int)
    @Slot(int, bool)
    def removeKey(self, index: int, delete_file: bool = False) -> None:
        if not (0 <= index < len(self._keys)):
            return

        item = self._keys[index]
        key_id = item["id"]
        file_path = Path(item["location"])

        if delete_file and file_path.is_file():
            try:
                file_path.unlink()
            except OSError as exc:
                self.keyNotice.emit(
                    "File Deletion Failed",
                    f"Could not delete key file: {exc}",
                    True,
                )
                return

        self.beginRemoveRows(QModelIndex(), index, index)
        self._keys.pop(index)
        self.endRemoveRows()

        self._repo.delete(key_id)
        self.countChanged.emit()

    # --- Sharing Helpers (Copy, QR SVG, Export .pub) ---

    @Slot(str)
    def copyPublicKey(self, public_key: str) -> None:
        clipboard = QGuiApplication.clipboard()
        if clipboard and public_key:
            clipboard.setText(public_key)

    @Slot(str, result=str)
    def generateQrDataUri(self, public_key: str) -> str:
        if not public_key:
            return ""
        # Low error correction keeps ~2,000-char PQ recipient QR codes scannable
        qr = segno.make(public_key, error="L")
        buf = io.BytesIO()
        qr.save(buf, kind="svg", xmldecl=False, scale=6, border=2, dark="#1E293B")
        svg_text = buf.getvalue().decode("utf-8")
        return "data:image/svg+xml;utf8," + svg_text

    @Slot(str, str, result=QUrl)
    def getDefaultExportUrl(self, key_location: str, key_name: str) -> QUrl:
        parent_dir = (
            Path(key_location).parent
            if key_location
            else (Path.home() / ".config" / "age")
        )
        safe_stem = (key_name.strip().lower().replace(" ", "_") or "recipient") + ".pub"
        return QUrl.fromLocalFile(str(parent_dir / safe_stem))

    @Slot(str, str, QUrl)
    def exportPublicKeyFile(
        self, public_key: str, key_name: str, destination_url: QUrl
    ) -> None:
        if not destination_url.isLocalFile():
            return
        dest_path = Path(destination_url.toLocalFile())
        try:
            dest_path.parent.mkdir(parents=True, exist_ok=True)
            content = f"# QuantEnc public recipient: {key_name}\n{public_key.strip()}\n"
            dest_path.write_text(content, encoding="utf-8")
            self.keyNotice.emit(
                "Recipient Key Exported",
                f"Saved public key to {dest_path.name}",
                False,
            )
        except OSError as exc:
            self.keyNotice.emit(
                "Export Failed",
                f"Could not save recipient file: {exc}",
                True,
            )
