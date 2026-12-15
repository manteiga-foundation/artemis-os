"""Render matched Qt studies to an empty directory, never a release gallery."""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

os.environ.update(QT_QPA_PLATFORM='offscreen', QT_QUICK_BACKEND='software')
from PySide6.QtCore import QObject, QUrl, Qt, QPoint
from PySide6.QtGui import QGuiApplication, QFontDatabase
from PySide6.QtQml import QQmlComponent
from PySide6.QtQuick import QQuickView
from PySide6.QtTest import QTest

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = Path(sys.argv[1]).resolve()
OUT.mkdir(parents=True, exist_ok=False)
app = QGuiApplication([])
for font in (ROOT / 'shell/fonts').glob('*.woff'):
    QFontDatabase.addApplicationFont(str(font))


def study(base, variant):
    view = QQuickView()
    src = base if variant == 'A' else base / 'study'
    panel = '''Start { id: menu; objectName: "menu"; x: 14; y: 46; width: fullW; height: fullH
        world: StartWorld.startAt(stage.minute); minute: stage.minute; focus: true; onClose: open = false
        visible: open || p > 0
        EXTRA }'''
    if variant == 'C':
        panel = '''Orbit { id: menu; objectName: "menu"; anchors.centerIn: parent; width: 668; height: 292; focus: true; EXTRA }'''
    extra = '' if variant == 'A' else 'apps: stage.entries; onLaunch: id => stage.launched = id'
    if variant == 'B':
        extra += '; pinned: [apps[2], apps[3]]'
    qml = '''import QtQuick
import "world/start.mjs" as StartWorld
import "world/header.mjs" as World
Rectangle {
    id: stage; width: 1280; height: 800; color: "#02061a"
    property int minute: 621
    property string launched: ""
    property var entries: [
        {id:"org.gnome.Calculator", name:"Calculator", symbol:"software"},
        {id:"foot", name:"Foot", symbol:"terminal"},
        {id:"kitty", name:"Kitty", symbol:"terminal"},
        {id:"org.gnome.TextEditor", name:"Text Editor", symbol:"editor"}]
    Image { source: "BG"; anchors.fill: parent; fillMode: Image.Stretch }
    Rectangle { width: parent.width; height: 46; color: parent.color }
    Header { x: 14; y: 8; width: stage.width - 28; active: true; world: World.headerAt(stage.minute); startOpen: menu.open }
    PANEL
}'''.replace('PANEL', panel.replace('EXTRA', extra)).replace('BG', (base / 'docs/readme/glass.png').as_uri())
    url = QUrl.fromLocalFile(str(src / 'shell/Study.qml'))
    component = QQmlComponent(view.engine(), view)
    component.setData(qml.encode(), url)
    assert component.isReady(), component.errors()
    stage = component.create()
    view.setContent(url, component, stage)
    view.setResizeMode(QQuickView.SizeRootObjectToView)
    view.show()
    view.requestActivate()
    menu = stage.findChild(QObject, 'menu')

    def capture():
        # Redraw the complete scene: the software window backing store can
        # retain old pixels when a clipped panel shrinks to zero height.
        result = stage.grabToImage()
        for _ in range(100):
            if not result.image().isNull():
                return result.image()
            QTest.qWait(5)
        raise TimeoutError('No Qt frame')

    for width, height in [(1280, 800), (1440, 900)]:
        view.resize(width, height)
        for state, minute in [('calm', 552), ('developing', 621), ('containing', 658)]:
            stage.setProperty('minute', minute)
            stage.setProperty('launched', '')
            QTest.qWait(550)
            background = capture().pixelColor(400, 550)
            assert background.name() != '#040b26', 'closed Start should be unmapped'
            menu.setProperty('open', True)
            if variant == 'B':
                QTest.keyClick(view, Qt.Key_Tab)
            name = f'{variant}-{width}-{state}'
            for i in range(26):
                if 7 <= i < 13:
                    QTest.keyClick(view, 'editor'[i - 7])
                if i == 20:
                    QTest.keyClick(view, Qt.Key_Return)
                QTest.qWait(50 if state == 'developing' and width == 1280 or i < 7 else 23)
                record = state == 'developing' and width == 1280
                if record or i in (6, 19):
                    image = capture()
                if i in (6, 19):
                    if variant == 'B':
                        assert image.pixelColor(400, 550) == background, 'shelf left an old frame behind'
                    assert image.save(str(OUT / f'{name}-{i}.png'))
                if record:
                    assert image.save(str(OUT / f'{variant}-{i:02}.png'))
            assert not menu.property('open')
            if variant == 'A':
                assert menu.property('chosen') == 'editor' and not stage.property('launched')
            else:
                assert stage.property('launched') == 'org.gnome.TextEditor'
            print(name, stage.property('launched') or 'sample only')
    if variant == 'C':
        menu.setProperty('open', True)
        assert [a['id'] for a in menu.property('results').toVariant()] == ['org.gnome.Calculator', 'foot', 'kitty', 'org.gnome.TextEditor']
        QTest.keyClick(view, Qt.Key_Down)
        QTest.qWait(60)
        QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, QPoint(720, 480))
        assert stage.property('launched') == 'foot'
    view.close()


with tempfile.TemporaryDirectory() as directory:
    base = Path(directory)
    archive = subprocess.check_output(['git', 'archive', '68c1547bd8b069462c886691c0e1766d8a16f948', 'shell', 'docs/readme/glass.png'], cwd=ROOT)
    subprocess.run(['tar', '-xf', '-', '-C', directory], input=archive, check=True)
    # Stage alternative beside the product components, never in the live shell.
    shutil.copytree(ROOT / 'shell', base / 'study/shell')
    shutil.copy(HERE / 'Orbit.qml', base / 'study/shell')
    for variant in sys.argv[2] if len(sys.argv) > 2 else 'ABC':
        study(base, variant)
