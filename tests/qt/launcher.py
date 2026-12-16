"""Offscreen integration check. No compositor, SSH, user settings or executable launches."""
import os
import tempfile
from pathlib import Path

os.environ.update(QT_QPA_PLATFORM='offscreen', QT_QUICK_BACKEND='software')
from PySide6.QtCore import QObject, QPoint, Qt, QUrl
from PySide6.QtGui import QFontDatabase, QGuiApplication
from PySide6.QtQml import QQmlComponent
from PySide6.QtQuick import QQuickView
from PySide6.QtTest import QTest

ROOT = Path(__file__).resolve().parents[2]
app = QGuiApplication([])
for font in (ROOT / 'shell/fonts').glob('*.woff'):
    assert QFontDatabase.addApplicationFont(str(font)) >= 0

with tempfile.TemporaryDirectory() as tmp:
    def session():
        view = QQuickView()
        url = QUrl.fromLocalFile(str(ROOT / 'shell/LauncherTest.qml'))
        component = QQmlComponent(view.engine(), view)
        component.setData((ROOT / 'tests/qt/LauncherTest.qml').read_bytes(), url)
        assert component.isReady(), component.errors()
        scene = component.createWithInitialProperties({'settingsFile': QUrl.fromLocalFile(tmp + '/pins.ini')})
        assert scene, component.errors()
        view.setContent(url, component, scene)
        view.show()
        view.requestActivate()
        menu = scene.findChild(QObject, 'menu')
        menu.setProperty('open', True)
        QTest.qWait(400)
        return view, scene, menu

    view, scene, menu = session()
    key = lambda k, mod=Qt.NoModifier: QTest.keyClick(view, k, mod)
    key(Qt.Key_Tab)
    assert menu.property('local'), 'Tab must switch to local apps'
    for ch in 'editor':
        key(ch)
    def items(item):
        yield item
        for child in item.childItems():
            yield from items(child)

    footer = next(i for i in items(menu) if 'Ctrl+P' in str(i.property('text')))
    assert menu.property('fullH') <= 360, 'one result should give the Glass back its lower half'
    assert 245 < footer.mapToScene(QPoint()).y() < menu.property('fullH') - 12
    assert any(i.property('text') == 'THIS MACHINE   /   1 APPLICATION' for i in items(menu))
    key(Qt.Key_P, Qt.ControlModifier)
    QTest.qWait(100)
    assert scene.property('pinCount') == 1
    key(Qt.Key_Return)
    assert scene.property('launched') == 'org.gnome.TextEditor' and not menu.property('open')
    assert not menu.property('query'), 'a dismissed local query must not remain in Start'
    backup = Path(tmp, 'pins.ini').read_bytes()
    assert b'org.gnome.TextEditor' in backup and b'editor' not in backup and b'foot' not in backup
    view.close()
    view, scene, menu = session()
    assert scene.property('pinCount') == 1, 'restart lost a pin'
    point = scene.property('shortcut').toPoint()
    assert point.x() > 500
    QTest.mouseMove(view, point)
    QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, point)
    assert scene.property('launched') == 'org.gnome.TextEditor'
    key(Qt.Key_Tab)
    for ch in 'nonsense':
        key(ch)
    key(Qt.Key_Return)
    assert menu.property('open') and menu.property('query') == 'nonsense'
    key(Qt.Key_Escape)
    assert menu.property('open') and not menu.property('query')
    key(Qt.Key_Down)
    key(Qt.Key_P, Qt.ControlModifier)
    assert scene.property('pinCount') == 0
    key(Qt.Key_Escape)
    assert not menu.property('open')
    menu.setProperty('reducedMotion', True)
    menu.setProperty('open', True)
    assert menu.property('p') == 1
    QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, QPoint(711, 28))
    assert menu.property('local')
    scene.setProperty('launched', '')
    QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, QPoint(151, 213))
    assert scene.property('launched') == 'foot'
    view.close()
    assert b'org.gnome.TextEditor' not in Path(tmp, 'pins.ini').read_bytes()
    Path(tmp, 'pins.ini').write_bytes(backup)
    view, scene, menu = session()
    assert scene.property('pinCount') == 1 and not scene.property('launched')
    key(Qt.Key_Tab)
    key(Qt.Key_1, Qt.ControlModifier)
    assert scene.property('launched') == 'org.gnome.TextEditor', 'Ctrl+1 reopens the first shortcut'
    def reopen():
        scene.setProperty('launched', '')
        menu.setProperty('open', True)
        QTest.qWait(330)

    def click(name):
        point = QPoint(*map(int, menu.spot(name).split()))
        QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, point)
        QTest.qWait(50)

    reopen()
    click('group:system')
    click('tool:editor')
    assert scene.property('launched') == 'org.gnome.TextEditor', 'grouped editor did not launch'
    reopen()
    click('recent:terminal')
    assert scene.property('launched') == 'foot'
    reopen()
    for ch in 'editor':
        key(ch)
    key(Qt.Key_Return)
    assert scene.property('launched') == 'org.gnome.TextEditor'
    reopen()
    click('group:office')
    click('tool:mail')
    assert menu.property('open') and not scene.property('launched')
    assert 'not installed' in menu.property('hint').lower()
    click('group:system')
    click('tool:software')
    assert menu.property('local') and not menu.property('query')
    key(Qt.Key_Escape)
    reopen()
    assert hasattr(menu, 'sessionRequest'), 'session footer only dismisses Start'
    requests = []
    menu.sessionRequest.connect(requests.append)
    click('power:signout')
    assert not requests and menu.property('open') and menu.property('pendingExit') == 'signout'
    key(Qt.Key_Escape)
    assert not requests and menu.property('open') and not menu.property('pendingExit')
    click('power:restart')
    click('group:office')
    assert not menu.property('pendingExit')
    click('power:shutdown')
    QTest.qWait(3700)
    assert not menu.property('pendingExit') and not requests
    for action in ('restart', 'signout', 'shutdown'):
        click('power:' + action)
        assert menu.property('open') and menu.property('pendingExit') == action
        click('power:' + action)  # an ordinary double click must not end the session
        assert menu.property('open')
        QTest.qWait(600)
        click('power:' + action)
        assert not menu.property('open') and not menu.property('pendingExit')
        reopen()
    click('power:lock')
    assert requests == ['restart', 'signout', 'shutdown', 'lock']
    assert not menu.property('open')
    view.close()
    print('OK: local search, pin, dispatch, restart, rail click, no match, Escape and unpin')
