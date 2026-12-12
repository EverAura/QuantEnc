import ctypes
import sys
from pathlib import Path

from PySide6.QtCore import QUrl
from PySide6.QtGui import QFont, QFontDatabase, QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

import models.file_model
import models.key_model  # noqa: F401
from utils.win32_icon import apply_win32_icon
from version import APP_NAME, APP_VERSION

if __name__ == "__main__":
    if sys.platform == "win32":
        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID("QuantEnc.App")

    app = QGuiApplication(sys.argv)
    app.setApplicationName(APP_NAME)
    app.setApplicationVersion(APP_VERSION)
    base_dir = Path(__file__).resolve().parent

    logo_path = base_dir / "assets" / "logo.png"
    app_icon = QIcon(str(logo_path)) if logo_path.exists() else QIcon()
    if not app_icon.isNull():
        app.setWindowIcon(app_icon)

    font_path = base_dir / "fonts" / "JetBrainsMono-VariableFont_wght.ttf"
    font_id = QFontDatabase.addApplicationFont(str(font_path))
    if font_id != -1:
        family = QFontDatabase.applicationFontFamilies(font_id)[0]
        app.setFont(QFont(family, 10))

    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty(
        "appLogoUrl", QUrl.fromLocalFile(str(logo_path))
    )

    qml_file = base_dir / "qml" / "main.qml"
    engine.load(QUrl.fromLocalFile(str(qml_file)))
    if not engine.rootObjects():
        sys.exit(-1)

    root_window = engine.rootObjects()[0]
    if not app_icon.isNull():
        root_window.setIcon(app_icon)

    apply_win32_icon(root_window, logo_path)
    root_window.show()

    exit_code = app.exec()
    del engine
    sys.exit(exit_code)
