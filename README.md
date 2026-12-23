<div align="center">

<img src="assets/logo.png" alt="QuantEnc Logo" width="112" height="112" />

# QuantEnc

**Modern, Zero-Telemetry Desktop GUI for Post-Quantum File Encryption**

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Python 3.12+](https://img.shields.io/badge/Python-3.12%2B-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![UI: PySide6 & QML](https://img.shields.io/badge/UI-PySide6%20%2F%20QML-41CD52?logo=qt&logoColor=white)](https://doc.qt.io/qtforpython-6/)
[![Crypto: Official age 1.4.0+ Binaries](https://img.shields.io/badge/Crypto-age%20(PQ)-7C3AED)](#cryptographic-trust--official-binaries)
[![Telemetry: Zero](https://img.shields.io/badge/Telemetry-Zero%20%2F%20100%25%20Offline-0F766E)](#privacy--security-architecture)

*A frosted-glass, cross-platform desktop interface built on top of official [`age`](https://github.com/FiloSottile/age) v1.4.0+ binaries—designed for effortless post-quantum storage encryption, multi-recipient file sharing, backward-compatible legacy decryption, and complete local privacy.*

<p>
  <a href="https://github.com/EverAura/QuantEnc/releases/latest">
    <img src="https://img.shields.io/badge/Download_Latest_Release-5A2CA0?style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyNCIgaGVpZ2h0PSIyNCIgdmlld0JveD0iMCAwIDI0IDI0IiBmaWxsPSJub25lIiBzdHJva2U9IndoaXRlIiBzdHJva2Utd2lkdGg9IjIuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIj48cGF0aCBkPSJNMjEgMTV2NGEyIDIgMCAwIDEtMiAySDVhMiAyIDAgMCAxLTItMnYtNCIvPjxwb2x5bGluZSBwb2ludHM9IjcgMTAgMTIgMTUgMTcgMTAiLz48bGluZSB4MT0iMTIiIHgyPSIxMiIgeTE9IjE1IiB5Mj0iMyIvPjwvc3ZnPg==" alt="Download Latest Release" />
  </a>
  <a href="https://github.com/EverAura/QuantEnc/issues">
    <img src="https://img.shields.io/badge/Report_Bug-24292F?style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyNCIgaGVpZ2h0PSIyNCIgdmlld0JveD0iMCAwIDI0IDI0IiBmaWxsPSJub25lIiBzdHJva2U9IndoaXRlIiBzdHJva2Utd2lkdGg9IjIuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIj48cGF0aCBkPSJtOCAyIDEuODggMS44OCIvPjxwYXRoIGQ9Ik0xNC4xMiAzLjg4IDE2IDIiLz48cGF0aCBkPSJNOSA3LjEzdi0xYTMuMDAzIDMuMDAzIDAgMSAxIDYgMHYxIi8+PHBhdGggZD0iTTEyIDIwYy0zLjMgMC02LTIuNy02LTZ2LTNhNCA0IDAgMCAxIDQtNGg0YTQgNCAwIDAgMSA0IDR2M2MwIDMuMy0yLjcgNi02IDYiLz48cGF0aCBkPSJNMTIgMjB2LTkiLz48cGF0aCBkPSJNNi41MyA5QzQuNiA4LjggMyA3LjEgMyA1Ii8+PHBhdGggZD0iTTYgMTNIMiIvPjxwYXRoIGQ9Ik0zIDIxYzAtMi4xIDEuNy0zLjkgMy44LTQiLz48cGF0aCBkPSJNMjAuOTcgNWMwIDIuMS0xLjYgMy44LTMuNSA0Ii8+PHBhdGggZD0iTTIyIDEzaC00Ii8+PHBhdGggZD0iTTE3LjIgMTdjMi4xLjEgMy44IDEuOSAzLjggNCIvPjwvc3ZnPg==" alt="Report Bug" />
  </a>
  <a href="THIRD_PARTY_NOTICES.md">
    <img src="https://img.shields.io/badge/Third--Party_Notices-24292F?style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyNCIgaGVpZ2h0PSIyNCIgdmlld0JveD0iMCAwIDI0IDI0IiBmaWxsPSJub25lIiBzdHJva2U9IndoaXRlIiBzdHJva2Utd2lkdGg9IjIuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIj48cGF0aCBkPSJNMTUgMkg2YTIgMiAwIDAgMC0yIDJ2MTZhMiAyIDAgMCAwIDIgMmgxMmEyIDIgMCAwIDAgMi0yVjdaIi8+PHBhdGggZD0iTTE0IDJ2NGEyIDIgMCAwIDAgMiAyaDQiLz48cGF0aCBkPSJNMTAgOUg4Ii8+PHBhdGggZD0iTTE2IDEzSDgiLz48cGF0aCBkPSJNMTYgMTdIOCIvPjwvc3ZnPg==" alt="Third-Party Notices" />
  </a>
</p>

</div>

---

## Interface & Workflow Preview

| Spatial Dropzone Portal |
| :---: |
| ![Home Dropzone](assets/home.png) |

| Pre-Encryption Setup (Passphrase & Multi-Recipient PQ) | Post-Encryption & Decryption Workspace |
| :---: | :---: |
| ![Workspace Pre-Encryption](assets/workspace-1.png) | ![Workspace Post-Encryption](assets/workspace-2.png) |

| Saved Keys & Availability | Offline QR Code & Key Sharing |
| :---: | :---: |
| ![Keys List](assets/keys-list.png) | ![Key Share](assets/key-share.png) |

| Generate New Post-Quantum Key | Import Existing Keyfile |
| :---: | :---: |
| ![Create Key](assets/key-create.png) | ![Import Key](assets/key-import.png) |

---

## Key Features

- **Post-Quantum-First Cryptography (`age` v1.4.0+):**
  - **Passphrase Storage (`PQ scrypt`) & CSPRNG Generator:** Encrypt personal backups and archives with post-quantum passphrase protection via `age-plugin-batchpass`, or generate `>= 128-bit` post-quantum passphrases (`28` random characters at `~174 bits` or `10` EFF diceware words at `~129 bits`) with mandatory clipboard confirmation.
  - **Multi-Recipient Post-Quantum Sharing (`PQ`):** Generate native hybrid ML-KEM-768 + X25519 (`age1pq1...`) keypairs and encrypt files for one or multiple PQ recipients simultaneously.
  - **Legacy Decrypt-Only Compatibility (`X25519` & `SSH`):** Import existing classical `age` (`AGE-SECRET-KEY-1...`) or OpenSSH (`ssh-ed25519`, `ssh-rsa`) private keyfiles to decrypt legacy archives while blocking accidental non-quantum encryption.
- **Built-In Key Management System:**
  - Manage both **your own Post-Quantum keypairs** (for encryption and decryption) and **contacts' public `.pub` recipient files** together in the **Keys** tab.
  - Automatically upgrades a contact's public recipient entry into a full identity keypair if you later import its matching private key, and blocks duplicate key registrations.
  - Share public keys effortlessly via one-click clipboard copy, `.pub` file export (with a one-click **Open Folder** action upon saving), or high-contrast scannable **QR codes** rendered offline in memory via `segno`.
- **Smart File Inspection & Split Workspace:**
  - Automatically inspects dropped individual files via `age-inspect --json` upon ingestion, separating **Encrypted Files** (`PQ Pass`, `PQ Key`, or `Legacy Key`) on top from **Plain Files** on bottom.
  - Encrypt files **One by One (`.age`)** or bundle multiple files into a single archive (**`.tar.age`**) off the main UI thread.
  - Never overwrites existing files—output collisions resolve cleanly (`filename.ext (1).age` for encryption, `filename (1).ext` for decryption), and completed rows update in-place with a one-click **Open Folder** action.
- **Fluid Frosted-Glass QML UI:**
  - Frameless hardware-accelerated Qt Quick (`QML`) interface with real-time progress rings, drag-and-drop queues, and hover-grace error inspection cards.

---

## Supported Key Types & Sharing Workflows

QuantEnc enforces **Post-Quantum (`age1pq1...`)** keys for all new encryption while preserving backward-compatible decryption for existing classical private keys:

| Key Format | Prefix / Signature | Capabilities in QuantEnc | Notes |
| :--- | :--- | :--- | :--- |
| **Post-Quantum (`PQ`)** | `age1pq1...` / `AGE-SECRET-KEY-PQ-1...` | Generate, Import, Encrypt (Multi-Recipient), Decrypt, Share | Default hybrid ML-KEM-768 + X25519 standard in `age` v1.4.0+ |
| **Public PQ Recipients** | `.pub` keyfiles (`age1pq1...`) | Import `.pub` File, Encrypt (Multi-Recipient), Share | Encrypt files *for* contacts without needing their private key |
| **X25519 (Classical `age`)** | `AGE-SECRET-KEY-1...` | Import Private Key, Decrypt Only | Marked `Deprecated • Decrypt Only`; blocked from new encryption |
| **OpenSSH Keys** | `ssh-ed25519`, `ssh-rsa` | Import Private Key, Decrypt Only | Marked `Deprecated • Decrypt Only`; blocked from new encryption |

### How Key Sharing Works
1. **Share Your Public Key:** Open the **Keys** tab, click any saved Post-Quantum key to view its **offline QR code**, copy the `age1pq1...` recipient string, or export a `.pub` file to send to a contact.
2. **Add a Contact's Key:** Import a contact's `.pub` file in **Keys → From File**. QuantEnc validates that it is a Post-Quantum recipient and stores it as a **Recipient** entry.
3. **Encrypt for One or More Recipients:** Select **Post-Quantum Keys** in the workspace and toggle one or multiple saved PQ recipient chips to encrypt files so any selected recipient can unlock them.
4. **Automatic Keypair Upgrade:** If you previously saved a public key as a recipient and later import its matching private keyfile, QuantEnc automatically upgrades the entry in place into a full **Identity Keypair**.

---

## Keyboard Shortcuts

QuantEnc supports full keyboard navigation across views, modals, and key lists (use `Cmd` in place of `Ctrl` on macOS):

| Shortcut | Context | Action |
| :--- | :--- | :--- |
| **`Ctrl + 1`** / **`Ctrl + 2`** | Global | Switch between **Home** and **Keys** tabs |
| **`Ctrl + O`** | Home / Workspace / Decrypt | Open file or keyfile picker |
| **`Ctrl + N`** | Keys Tab | Open **Create / Import Key** form |
| **`Ctrl + Enter`** | Workspace / Key Form | Execute encryption or save new key |
| **`Enter`** | Decrypt Modal | Confirm passphrase or key decryption |
| **`Ctrl + C`** | Keys List / Key Share View | Copy highlighted or active public key |
| **`Ctrl + S`** | Key Share View | Export public key as a `.pub` file |
| **`Delete`** / **`Backspace`** | Keys List | Remove or delete highlighted key |
| **`Up`** / **`Down`** / **`Left`** / **`Right`** | Lists & Sliders | Navigate key entries and segmented toggles |
| **`Tab`** / **`Space`** | Global | Move focus across controls and toggle cards/buttons |
| **`Esc`** | Modals & Sub-views | Close active popup or return to previous screen |

---

## Cryptographic Trust & Official Binaries

QuantEnc **never implements custom cryptographic primitives**. Instead, it orchestrates the exact, unmodified official binaries published by the upstream [`age`](https://github.com/FiloSottile/age) (`v1.4.0+`) maintainers:

| Binary | Role in QuantEnc |
| :--- | :--- |
| **`age`** (`age.exe`) | Core streaming file encryption and decryption engine, executed with `AGE_PQC_REQUIRED=ALLOW_ONLY_DECRYPT` |
| **`age-keygen`** (`age-keygen.exe`) | Generation of native Post-Quantum (`age1pq1...`) keypairs by default (`age` v1.4.0+) and public key derivation (`-y`) |
| **`age-inspect`** (`age-inspect.exe`) | Non-destructive JSON header inspection (`--json`) to distinguish `PQ Pass`, `PQ Key`, and `Legacy Key` archives |
| **`age-plugin-batchpass`** (`age-plugin-batchpass.exe`) | Non-interactive passphrase handling via environment variables (never exposing passphrases in CLI process arguments) |

---

## Privacy & Security Architecture

- **100% Offline & Zero Telemetry:** QuantEnc collects zero analytics, crash reports, or usage metrics. Standalone builds explicitly strip Qt's location, positioning, sensors, WebSockets, WebView, WebChannel, QML network, and RemoteObjects modules at compile time.
- **Binary-Level Post-Quantum Policy (`AGE_PQC_REQUIRED=ALLOW_ONLY_DECRYPT`):** Every `age` subprocess runs with `AGE_PQC_REQUIRED=ALLOW_ONLY_DECRYPT` enforced in its environment, guaranteeing that all newly encrypted files use hybrid post-quantum cryptography while still allowing decryption of legacy archives.
- **No Private Keys in the Database:** The local SQLite database (`QuantEnc.db`) stores **only** key display names, key types, **public recipient strings**, and file path pointers. Your actual private key files remain untouched on disk wherever you choose to save them.
- **Passphrases Never Touch Disk or CLI Args:** Passphrases (whether user-entered or generated locally via Python's `secrets` CSPRNG) are passed strictly via process environment (`AGE_PASSPHRASE`) to `age-plugin-batchpass` and cleared from QML state immediately after dispatch.
- **Bounded Keyfile Validation:** Keyfile imports cap reads at `256 KB` and reject binary NUL-byte files upfront so accidentally selecting multi-gigabyte media files never stalls the UI or exhausts memory.

---

## Security & Data Safety Notice

- **Zero Recovery Guarantee:** QuantEnc uses strong post-quantum and classical cryptography (`age`). If you lose your private keyfile or forget your encryption passphrase, **your encrypted files cannot be recovered by anyone**. Always maintain secure offline backups of your keyfiles.
- **No Warranty:** This software is provided *"as is"*, without warranty of any kind, under the terms of the [GNU General Public License v3.0](LICENSE). Always verify backups of critical data before deleting original plaintext files.

---

## Data & File Locations Across Platforms

QuantEnc keeps all user data transparent and predictable across **Windows**, **macOS**, and **Linux**:

### 1. Application Database (`QuantEnc.db`)
Managed via `QStandardPaths.AppDataLocation` (contains only key metadata, public recipient text, and keyfile paths—never private key material):

| Platform | Default `QuantEnc.db` Location |
| :--- | :--- |
| **Windows** | `C:\Users\<Username>\AppData\Roaming\QuantEnc\QuantEnc.db` |
| **macOS** | `~/Library/Application Support/QuantEnc/QuantEnc.db` |
| **Linux** | `~/.local/share/QuantEnc/QuantEnc.db` |

### 2. Generated Keypairs
When creating a new keypair in the **Keys** tab, you choose the destination folder directly. If left at the default location, keys are saved to:

| Platform | Default Keypair Directory |
| :--- | :--- |
| **Windows** | `C:\Users\<Username>\.config\age\<key_name>.key` |
| **macOS** | `~/.config/age/<key_name>.key` |
| **Linux** | `~/.config/age/<key_name>.key` |

### 3. Encrypted & Decrypted Output Files
- **Single-File Encryption / Decryption:** Output files are written directly next to the source file (e.g., `report.pdf` → `report.pdf.age`, and `report.pdf.age` → `report (1).pdf`). Completed rows update to the new output filename with a one-click **Open Folder** button.
- **Batch `.tar.age` Archives:** When bundling multiple files into a single `.tar.age` archive, the output archive is created in the same directory as the first file in the queue (temporary staging `.tmp.tar` files are created alongside it and automatically deleted immediately upon completion).

---

## Building from Source

### Prerequisites
- **Python 3.12+** (64-bit)
- **Git** & a C/C++ compiler toolchain (MSVC or MinGW64 on Windows, GCC/Clang on Linux, Xcode Command Line Tools on macOS) for Nuitka standalone builds

> [!NOTE]
> On Windows, manual compiler installation is optional. Nuitka can automatically download and configure Zig or MinGW64 on first run.

### 1. Clone & Install Dependencies

```bash
git clone https://github.com/EverAura/QuantEnc.git
cd QuantEnc

python -m venv .venv
# Windows:
.venv\Scripts\activate
# macOS / Linux:
source .venv/bin/activate

pip install --upgrade pip
pip install -r requirements-dev.txt
```

### 2. Fetch Official `age` Binaries

Run the setup script to download the official maintainer binaries from `FiloSottile/age` GitHub Releases and verify their SHA-256 digests before extracting into `bin/`:

```bash
python scripts/setup_bins.py
```

### 3. Run in Development Mode & Execute Tests

```bash
# Run the backend & service test suite
pytest -v

# Launch QuantEnc
python main.py
```

### 4. Compile Standalone Release Binary with Nuitka

> [!NOTE]
> **Platform Availability:** Automated pre-built release binaries with SHA-256 checksums are published for **Windows (`x64`)**, **Linux (`x64`)**, and **macOS (`arm64`)** via [GitHub Releases](https://github.com/EverAura/QuantEnc/releases). On macOS, because the `.app` bundle uses ad-hoc code signing, run `xattr -cr QuantEnc.app` in Terminal if Gatekeeper blocks opening an unsigned third-party download.

#### Windows (`QuantEnc.exe`)

```bash
python -m nuitka --standalone --enable-plugin=pyside6 --include-qt-plugins=qml,imageformats --include-data-dir=qml=qml --include-raw-dir=bin=bin --noinclude-data-files=bin/.gitkeep --noinclude-data-files=PySide6/qml/QtWebEngine/** --noinclude-data-files=PySide6/qml/QtQuick3D/** --noinclude-data-files=PySide6/qml/QtMultimedia/** --noinclude-data-files=PySide6/qml/QtCharts/** --noinclude-data-files=PySide6/qml/QtGraphs/** --noinclude-data-files=PySide6/qml/QtLocation/** --noinclude-data-files=PySide6/qml/QtPositioning/** --noinclude-data-files=PySide6/qml/QtSensors/** --noinclude-data-files=PySide6/qml/QtTest/** --noinclude-data-files=PySide6/qml/QtVirtualKeyboard/** --noinclude-data-files=PySide6/qml/Qt3D/** --noinclude-data-files=PySide6/translations/** --include-data-dir=fonts=fonts --include-data-files=assets/logo.png=assets/logo.png --include-data-files=assets/eff_large_wordlist.txt=assets/eff_large_wordlist.txt --include-data-files=LICENSE=LICENSE --include-data-files=THIRD_PARTY_NOTICES.md=THIRD_PARTY_NOTICES.md --windows-icon-from-ico=assets/logo.ico --windows-console-mode=disable --nofollow-import-to=PySide6.QtWebEngineCore,PySide6.QtWebEngineQuick,PySide6.QtWebEngineWidgets,PySide6.Qt3DCore,PySide6.Qt3DRender,PySide6.QtMultimedia,PySide6.QtCharts,PySide6.QtPdf,PySide6.QtLocation,PySide6.QtPositioning,PySide6.QtSensors,PySide6.QtWebSockets,PySide6.QtWebChannel,PySide6.QtWebView,PySide6.QtRemoteObjects,PySide6.QtDataVisualization,PySide6.QtGraphs,PySide6.QtSpatialAudio,PySide6.QtTextToSpeech,PySide6.QtVirtualKeyboard,PySide6.QtStateMachine,PySide6.QtScxml,PySide6.QtTest,PySide6.QtQuickTest --noinclude-dlls=*Qt6WebEngine* --noinclude-dlls=*Qt6Pdf* --noinclude-dlls=*Qt63D* --noinclude-dlls=*Qt6Multimedia* --noinclude-dlls=*Qt6Charts* --noinclude-dlls=*Qt6Quick3D* --noinclude-dlls=*Qt6Location* --noinclude-dlls=*Qt6Positioning* --noinclude-dlls=*Qt6Sensors* --noinclude-dlls=*Qt6WebSockets* --noinclude-dlls=*Qt6WebChannel* --noinclude-dlls=*Qt6WebView* --noinclude-dlls=*Qt6QmlNetwork* --noinclude-dlls=*Qt6RemoteObjects* --noinclude-dlls=*Qt6DataVisualization* --noinclude-dlls=*Qt6Graphs* --noinclude-dlls=*Qt6QuickParticles* --noinclude-dlls=*Qt6SpatialAudio* --noinclude-dlls=*Qt6TextToSpeech* --noinclude-dlls=*Qt6VirtualKeyboard* --noinclude-dlls=*Qt6StateMachine* --noinclude-dlls=*Qt6Scxml* --noinclude-dlls=*Qt6Test* --noinclude-dlls=*Qt6QuickTest* --noinclude-dlls=*Qt6QuickTimeline* --noinclude-dlls=*Qt6QuickVectorImage* --noinclude-dlls=*Qt6QuickControls2Fluent* --noinclude-dlls=*Qt6QuickControls2Material* --noinclude-dlls=*Qt6QuickControls2Universal* --noinclude-dlls=*Qt6QuickControls2Fusion* --noinclude-dlls=*Qt6QuickControls2Imagine* --noinclude-dlls=*Qt6Labs* --noinclude-dlls=opengl32sw.dll --output-dir=dist --output-filename=QuantEnc.exe main.py
```

#### Linux (`QuantEnc`)

```bash
python -m nuitka --standalone --assume-yes-for-downloads --enable-plugin=pyside6 --include-qt-plugins=qml,imageformats --include-data-dir=qml=qml --include-raw-dir=bin=bin --noinclude-data-files=bin/.gitkeep --noinclude-data-files=PySide6/qml/QtWebEngine/** --noinclude-data-files=PySide6/qml/QtQuick3D/** --noinclude-data-files=PySide6/qml/QtMultimedia/** --noinclude-data-files=PySide6/qml/QtCharts/** --noinclude-data-files=PySide6/qml/QtGraphs/** --noinclude-data-files=PySide6/qml/QtLocation/** --noinclude-data-files=PySide6/qml/QtPositioning/** --noinclude-data-files=PySide6/qml/QtSensors/** --noinclude-data-files=PySide6/qml/QtTest/** --noinclude-data-files=PySide6/qml/QtVirtualKeyboard/** --noinclude-data-files=PySide6/qml/Qt3D/** --noinclude-data-files=PySide6/translations/** --include-data-dir=fonts=fonts --include-data-files=assets/logo.png=assets/logo.png --include-data-files=assets/eff_large_wordlist.txt=assets/eff_large_wordlist.txt --include-data-files=LICENSE=LICENSE --include-data-files=THIRD_PARTY_NOTICES.md=THIRD_PARTY_NOTICES.md --nofollow-import-to=PySide6.QtWebEngineCore,PySide6.QtWebEngineQuick,PySide6.QtWebEngineWidgets,PySide6.Qt3DCore,PySide6.Qt3DRender,PySide6.QtMultimedia,PySide6.QtCharts,PySide6.QtPdf,PySide6.QtLocation,PySide6.QtPositioning,PySide6.QtSensors,PySide6.QtWebSockets,PySide6.QtWebChannel,PySide6.QtWebView,PySide6.QtRemoteObjects,PySide6.QtDataVisualization,PySide6.QtGraphs,PySide6.QtSpatialAudio,PySide6.QtTextToSpeech,PySide6.QtVirtualKeyboard,PySide6.QtStateMachine,PySide6.QtScxml,PySide6.QtTest,PySide6.QtQuickTest --noinclude-dlls=*Qt6WebEngine* --noinclude-dlls=*Qt6Pdf* --noinclude-dlls=*Qt63D* --noinclude-dlls=*Qt6Multimedia* --noinclude-dlls=*Qt6Charts* --noinclude-dlls=*Qt6Quick3D* --noinclude-dlls=*Qt6Location* --noinclude-dlls=*Qt6Positioning* --noinclude-dlls=*Qt6Sensors* --noinclude-dlls=*Qt6WebSockets* --noinclude-dlls=*Qt6WebChannel* --noinclude-dlls=*Qt6WebView* --noinclude-dlls=*Qt6QmlNetwork* --noinclude-dlls=*Qt6RemoteObjects* --noinclude-dlls=*Qt6DataVisualization* --noinclude-dlls=*Qt6Graphs* --noinclude-dlls=*Qt6QuickParticles* --noinclude-dlls=*Qt6SpatialAudio* --noinclude-dlls=*Qt6TextToSpeech* --noinclude-dlls=*Qt6VirtualKeyboard* --noinclude-dlls=*Qt6StateMachine* --noinclude-dlls=*Qt6Scxml* --noinclude-dlls=*Qt6Test* --noinclude-dlls=*Qt6QuickTest* --noinclude-dlls=*Qt6QuickTimeline* --noinclude-dlls=*Qt6QuickVectorImage* --noinclude-dlls=*Qt6QuickControls2Fluent* --noinclude-dlls=*Qt6QuickControls2Material* --noinclude-dlls=*Qt6QuickControls2Universal* --noinclude-dlls=*Qt6QuickControls2Fusion* --noinclude-dlls=*Qt6QuickControls2Imagine* --noinclude-dlls=*Qt6Labs* --output-dir=dist --output-filename=QuantEnc main.py
```

#### macOS (`QuantEnc.app`)

```bash
python -m nuitka --standalone --assume-yes-for-downloads --enable-plugin=pyside6 --include-qt-plugins=qml,imageformats --include-data-dir=qml=qml --include-raw-dir=bin=bin --noinclude-data-files=bin/.gitkeep --noinclude-data-files=PySide6/qml/QtWebEngine/** --noinclude-data-files=PySide6/qml/QtQuick3D/** --noinclude-data-files=PySide6/qml/QtMultimedia/** --noinclude-data-files=PySide6/qml/QtCharts/** --noinclude-data-files=PySide6/qml/QtGraphs/** --noinclude-data-files=PySide6/qml/QtLocation/** --noinclude-data-files=PySide6/qml/QtPositioning/** --noinclude-data-files=PySide6/qml/QtSensors/** --noinclude-data-files=PySide6/qml/QtTest/** --noinclude-data-files=PySide6/qml/QtVirtualKeyboard/** --noinclude-data-files=PySide6/qml/Qt3D/** --noinclude-data-files=PySide6/translations/** --include-data-dir=fonts=fonts --include-data-files=assets/logo.png=assets/logo.png --include-data-files=assets/eff_large_wordlist.txt=assets/eff_large_wordlist.txt --include-data-files=LICENSE=LICENSE --include-data-files=THIRD_PARTY_NOTICES.md=THIRD_PARTY_NOTICES.md --macos-create-app-bundle --macos-app-name=QuantEnc --macos-app-icon=assets/logo.png --nofollow-import-to=PySide6.QtWebEngineCore,PySide6.QtWebEngineQuick,PySide6.QtWebEngineWidgets,PySide6.Qt3DCore,PySide6.Qt3DRender,PySide6.QtMultimedia,PySide6.QtCharts,PySide6.QtPdf,PySide6.QtLocation,PySide6.QtPositioning,PySide6.QtSensors,PySide6.QtWebSockets,PySide6.QtWebChannel,PySide6.QtWebView,PySide6.QtRemoteObjects,PySide6.QtDataVisualization,PySide6.QtGraphs,PySide6.QtSpatialAudio,PySide6.QtTextToSpeech,PySide6.QtVirtualKeyboard,PySide6.QtStateMachine,PySide6.QtScxml,PySide6.QtTest,PySide6.QtQuickTest --noinclude-dlls=*Qt6WebEngine* --noinclude-dlls=*Qt6Pdf* --noinclude-dlls=*Qt63D* --noinclude-dlls=*Qt6Multimedia* --noinclude-dlls=*Qt6Charts* --noinclude-dlls=*Qt6Quick3D* --noinclude-dlls=*Qt6Location* --noinclude-dlls=*Qt6Positioning* --noinclude-dlls=*Qt6Sensors* --noinclude-dlls=*Qt6WebSockets* --noinclude-dlls=*Qt6WebChannel* --noinclude-dlls=*Qt6WebView* --noinclude-dlls=*Qt6QmlNetwork* --noinclude-dlls=*Qt6RemoteObjects* --noinclude-dlls=*Qt6DataVisualization* --noinclude-dlls=*Qt6Graphs* --noinclude-dlls=*Qt6QuickParticles* --noinclude-dlls=*Qt6SpatialAudio* --noinclude-dlls=*Qt6TextToSpeech* --noinclude-dlls=*Qt6VirtualKeyboard* --noinclude-dlls=*Qt6StateMachine* --noinclude-dlls=*Qt6Scxml* --noinclude-dlls=*Qt6Test* --noinclude-dlls=*Qt6QuickTest* --noinclude-dlls=*Qt6QuickTimeline* --noinclude-dlls=*Qt6QuickVectorImage* --noinclude-dlls=*Qt6QuickControls2Fluent* --noinclude-dlls=*Qt6QuickControls2Material* --noinclude-dlls=*Qt6QuickControls2Universal* --noinclude-dlls=*Qt6QuickControls2Fusion* --noinclude-dlls=*Qt6QuickControls2Imagine* --noinclude-dlls=*Qt6Labs* --output-dir=dist --output-filename=QuantEnc main.py
```

See [`.github/workflows/release.yml`](.github/workflows/release.yml) for the automated Windows, Linux, and macOS CI build and SHA-256 checksum packaging pipeline.

---

## Credits & Open-Source Acknowledgments

QuantEnc stands on the shoulders of exceptional open-source projects:

| Project | Author / Maintainer | License | Role |
| :--- | :--- | :--- | :--- |
| **[`age`](https://github.com/FiloSottile/age)** | Filippo Valsorda & contributors | BSD-3-Clause | Core file encryption, key generation, and inspection binaries |
| **[`PySide6` / `Qt 6`](https://www.qt.io/)** | The Qt Company | LGPL-3.0-only | Cross-platform Qt Quick (`QML`) UI & `QProcess` runtime |
| **[`segno`](https://github.com/heuer/segno)** | Lars Heuer | BSD-3-Clause | Pure-Python micro & standard QR SVG generation |
| **[`Nuitka`](https://nuitka.net)** | Kay Hayen | Apache-2.0 | Ahead-of-time Python-to-C/C++ standalone compilation |
| **[`EFF Diceware Wordlist`](https://eff.org/deeplinks/2016/07/new-wordlists-random-passphrases)** | Electronic Frontier Foundation | CC-BY-3.0 | 7,776-word list for post-quantum passphrase generation |
| **[`JetBrains Mono`](https://www.jetbrains.com/lp/mono/)** | JetBrains | SIL OFL-1.1 | Monospace typography used throughout the interface |
| **[`Material Symbols`](https://google.com)** | Google | Apache-2.0 | Vector UI iconography |

See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for full license texts and redistribution notices.

---

## License

QuantEnc is free and open-source software licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see the [`LICENSE`](LICENSE) file for full details.
