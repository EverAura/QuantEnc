import sqlite3
from pathlib import Path

from PySide6.QtCore import QStandardPaths


def get_db_path() -> Path:
    raw_loc = QStandardPaths.writableLocation(QStandardPaths.AppDataLocation)
    if raw_loc:
        data_dir = Path(raw_loc)
    else:
        data_dir = Path(__file__).resolve().parent.parent / "data"
    data_dir.mkdir(parents=True, exist_ok=True)
    return data_dir / "QuantEnc.db"


class KeyRepository:
    def __init__(self, db_path: Path | None = None):
        self.db_path = db_path or get_db_path()
        self._init_db()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        return conn

    def _init_db(self) -> None:
        with self._connect() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS keys (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT NOT NULL,
                    key_type TEXT NOT NULL,
                    public_key TEXT NOT NULL UNIQUE,
                    location TEXT NOT NULL,
                    is_recipient INTEGER NOT NULL DEFAULT 0,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
                """
            )

    def fetch_all(self) -> list[dict]:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT id, name, key_type, public_key, location, is_recipient FROM keys ORDER BY id ASC"
            ).fetchall()
            return [
                {
                    "id": row["id"],
                    "name": row["name"],
                    "keyType": row["key_type"],
                    "publicKey": row["public_key"],
                    "location": row["location"],
                    "isRecipient": bool(row["is_recipient"]),
                }
                for row in rows
            ]

    def insert(
        self,
        name: str,
        key_type: str,
        public_key: str,
        location: str,
        is_recipient: bool = False,
    ) -> dict:
        with self._connect() as conn:
            cursor = conn.execute(
                "INSERT INTO keys (name, key_type, public_key, location, is_recipient) VALUES (?, ?, ?, ?, ?)",
                (name, key_type, public_key, location, int(is_recipient)),
            )
            return {
                "id": cursor.lastrowid,
                "name": name,
                "keyType": key_type,
                "publicKey": public_key,
                "location": location,
                "isRecipient": is_recipient,
            }

    def upgrade_to_identity(
        self, key_id: int, new_name: str, new_location: str
    ) -> None:
        with self._connect() as conn:
            conn.execute(
                "UPDATE keys SET name = ?, location = ?, is_recipient = 0 WHERE id = ?",
                (new_name, new_location, key_id),
            )

    def delete(self, key_id: int) -> None:
        with self._connect() as conn:
            conn.execute("DELETE FROM keys WHERE id = ?", (key_id,))
