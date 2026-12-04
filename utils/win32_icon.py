import ctypes
import sys
from pathlib import Path

from PySide6.QtCore import Qt
from PySide6.QtGui import QImage

_WIN32_ICONS = []


def apply_win32_icon(window, image_path: Path) -> None:
    """Bind HICONs to both HWND and WNDCLASSEX before show() for reliable Windows taskbar icons."""
    if sys.platform != "win32" or not image_path.exists():
        return

    img = QImage(str(image_path))
    if img.isNull():
        return

    hicon_sm = img.scaled(
        16,
        16,
        Qt.AspectRatioMode.KeepAspectRatio,
        Qt.TransformationMode.SmoothTransformation,
    ).toHICON()
    hicon_lg = img.scaled(
        48,
        48,
        Qt.AspectRatioMode.KeepAspectRatio,
        Qt.TransformationMode.SmoothTransformation,
    ).toHICON()
    _WIN32_ICONS.extend([hicon_sm, hicon_lg])

    hwnd = int(window.winId())
    user32 = ctypes.windll.user32

    get_ex = getattr(user32, "GetWindowLongPtrW", user32.GetWindowLongW)
    set_ex = getattr(user32, "SetWindowLongPtrW", user32.SetWindowLongW)
    set_ex(hwnd, -20, get_ex(hwnd, -20) | 0x00040000)  # GWL_EXSTYLE |= WS_EX_APPWINDOW

    if hicon_sm:
        user32.SendMessageW(hwnd, 0x0080, 0, hicon_sm)  # WM_SETICON, ICON_SMALL
    if hicon_lg:
        user32.SendMessageW(hwnd, 0x0080, 1, hicon_lg)  # WM_SETICON, ICON_BIG

    set_cls = getattr(user32, "SetClassLongPtrW", user32.SetClassLongW)
    if hicon_lg:
        set_cls(hwnd, -14, hicon_lg)  # GCLP_HICON
    if hicon_sm:
        set_cls(hwnd, -34, hicon_sm)  # GCLP_HICONSM
