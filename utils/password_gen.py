import secrets
import string
from functools import lru_cache
from pathlib import Path

_CHAR_ALPHABET = string.ascii_letters + string.digits + "!@#$%^&*-_=+?"
_SYS_RNG = secrets.SystemRandom()
_CHAR_LENGTH = 28
_WORD_COUNT = 10


@lru_cache(maxsize=1)
def _load_wordlist() -> tuple[str, ...]:
    wordlist_path = (
        Path(__file__).resolve().parent.parent / "assets" / "eff_large_wordlist.txt"
    )
    words = tuple(
        w.strip()
        for w in wordlist_path.read_text(encoding="utf-8").splitlines()
        if w.strip()
    )
    if len(words) < 7776:
        raise RuntimeError(
            f"EFF wordlist incomplete ({len(words)} words); expected 7776 for >=128-bit PQ entropy."
        )
    return words


def generate_pq_passphrase(word_mode: bool = False) -> str:
    """Generate a >=128-bit post-quantum CSPRNG passphrase (28 chars or 10 EFF diceware words)."""
    if word_mode:
        words = _load_wordlist()
        return "-".join(secrets.choice(words) for _ in range(_WORD_COUNT))

    chars = [
        secrets.choice(string.ascii_lowercase),
        secrets.choice(string.ascii_uppercase),
        secrets.choice(string.digits),
        secrets.choice("!@#$%^&*-_=+?"),
    ]
    chars.extend(
        secrets.choice(_CHAR_ALPHABET) for _ in range(_CHAR_LENGTH - len(chars))
    )
    _SYS_RNG.shuffle(chars)
    return "".join(chars)
