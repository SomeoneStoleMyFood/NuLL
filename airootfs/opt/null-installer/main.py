#!/usr/bin/env python3
import os
import subprocess
import sys
from pathlib import Path

os.environ.setdefault("QT_ENABLE_HIGHDPI_SCALING", "1")
os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")

from PySide6.QtCore import QTimer, QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

from backend import InstallerBackend


def main() -> int:
    kiosk = "--kiosk" in sys.argv
    app = QGuiApplication(sys.argv)
    app.setApplicationName("NuLL Installer")

    backend = InstallerBackend()
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("backend", backend)

    qml_path = Path(__file__).resolve().parent / "qml" / "Main.qml"
    engine.load(QUrl.fromLocalFile(str(qml_path)))

    if not engine.rootObjects():
        return 1

    root = engine.rootObjects()[0]
    root.setProperty("kioskMode", kiosk)
    if kiosk:
        root.showFullScreen()
        QTimer.singleShot(150, lambda: subprocess.Popen(["plymouth", "quit"]))
    else:
        root.showMaximized()

    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
