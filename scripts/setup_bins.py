#!/usr/bin/env python3
"""
Download and verify official FiloSottile/age release binaries (`age`, `age-keygen`,
`age-inspect`, and `age-plugin-batchpass`) for the current OS & architecture
into `QuantEnc/bin/`.

Usage:
    python scripts/setup_bins.py
    python scripts/setup_bins.py --version v1.4.0
"""

from __future__ import annotations

import argparse
import hashlib
import io
import os
import platform
import re
import shutil
import stat
import sys
import tarfile
import urllib.request
import zipfile
from pathlib import Path

DEFAULT_AGE_VERSION = "v1.4.0"
REQUIRED_TOOLS = ("age", "age-keygen", "age-inspect", "age-plugin-batchpass")


def detect_target() -> tuple[str, str, str]:
    """Return (os_tag, arch_tag, archive_ext) matching FiloSottile/age releases."""
    sys_name = sys.platform
    if sys_name.startswith("win"):
        os_tag = "windows"
        ext = "zip"
    elif sys_name == "darwin":
        os_tag = "darwin"
        ext = "tar.gz"
    elif sys_name.startswith("linux"):
        os_tag = "linux"
        ext = "tar.gz"
    else:
        raise RuntimeError(f"Unsupported operating system: {sys_name}")

    machine = platform.machine().lower()
    if machine in ("x86_64", "amd64"):
        arch_tag = "amd64"
    elif machine in ("aarch64", "arm64"):
        arch_tag = "arm64"
    else:
        raise RuntimeError(f"Unsupported CPU architecture: {machine}")

    return os_tag, arch_tag, ext


def fetch_github_sha256(version: str, archive_name: str) -> str:
    """Fetch the official SHA-256 digest from GitHub's expanded release assets page."""

    assets_url = (
        f"https://github.com/FiloSottile/age/releases/expanded_assets/{version}"
    )

    req = urllib.request.Request(
        assets_url,
        headers={"User-Agent": "QuantEnc-setup-bins"},
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        html = resp.read().decode("utf-8", errors="replace")

    pos = html.find(archive_name)
    if pos == -1:
        raise RuntimeError(
            f"Asset {archive_name} not found in FiloSottile/age release {version}"
        )

    match = re.search(r"sha256:([0-9a-fA-F]{64})", html[pos : pos + 4000])
    if not match:
        raise RuntimeError(
            f"No SHA-256 digest found for {archive_name} in release {version}"
        )

    return match.group(1).lower()


def install_binaries(version: str, bin_dir: Path, force: bool = False) -> None:
    bin_dir.mkdir(parents=True, exist_ok=True)
    os_tag, arch_tag, ext = detect_target()
    exe_suffix = ".exe" if os_tag == "windows" else ""

    expected_files = [bin_dir / f"{tool}{exe_suffix}" for tool in REQUIRED_TOOLS]
    if not force and all(p.is_file() for p in expected_files):
        print(f"[setup_bins] All binaries already present in {bin_dir}")
        return

    archive_name = f"age-{version}-{os_tag}-{arch_tag}.{ext}"
    expected_sha256 = fetch_github_sha256(version, archive_name)

    url = (
        f"https://github.com/FiloSottile/age/releases/download/{version}/{archive_name}"
    )
    print(f"[setup_bins] Downloading {url} ...")

    req = urllib.request.Request(url, headers={"User-Agent": "QuantEnc-setup-bins"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        raw_bytes = resp.read()

    actual_sha256 = hashlib.sha256(raw_bytes).hexdigest().lower()
    if actual_sha256 != expected_sha256:
        raise RuntimeError(
            f"SHA-256 mismatch for {archive_name}!\n"
            f"  Expected: {expected_sha256}\n"
            f"  Actual:   {actual_sha256}"
        )
    print(f"[setup_bins] Verified SHA-256: {actual_sha256}")

    wanted_names = {f"{tool}{exe_suffix}" for tool in REQUIRED_TOOLS}
    extracted: set[str] = set()

    if ext == "zip":
        with zipfile.ZipFile(io.BytesIO(raw_bytes)) as zf:
            for info in zf.infolist():
                if info.is_dir():
                    continue
                base = Path(info.filename).name
                if base in wanted_names:
                    dest = bin_dir / base
                    with zf.open(info) as src, open(dest, "wb") as dst:
                        shutil.copyfileobj(src, dst)
                    extracted.add(base)
    else:
        with tarfile.open(fileobj=io.BytesIO(raw_bytes), mode="r:gz") as tf:
            for member in tf.getmembers():
                if not member.isfile():
                    continue
                base = Path(member.name).name
                if base in wanted_names:
                    dest = bin_dir / base
                    file_obj = tf.extractfile(member)
                    if file_obj is not None:
                        with file_obj, open(dest, "wb") as dst:
                            shutil.copyfileobj(file_obj, dst)
                        dest.chmod(
                            dest.stat().st_mode
                            | stat.S_IXUSR
                            | stat.S_IXGRP
                            | stat.S_IXOTH
                        )
                        extracted.add(base)

    missing = wanted_names - extracted
    if missing:
        raise RuntimeError(
            f"Archive {archive_name} did not contain expected binaries: {sorted(missing)}"
        )

    for tool_name in sorted(extracted):
        print(f"[setup_bins] Installed {bin_dir / tool_name}")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Fetch and verify official age binaries into QuantEnc/bin/."
    )
    parser.add_argument(
        "--version",
        default=os.environ.get("AGE_VERSION", DEFAULT_AGE_VERSION),
        help=f"FiloSottile/age release tag (default: {DEFAULT_AGE_VERSION})",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Re-download even if binaries already exist in bin/",
    )
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parent.parent
    bin_dir = project_root / "bin"
    install_binaries(version=args.version, bin_dir=bin_dir, force=args.force)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
