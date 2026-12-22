"""Exercise the real scripted exchange and header in Qt, without rendering 3D or contacting a VM."""
import json
import os
from pathlib import Path

os.environ.update(QT_QPA_PLATFORM='offscreen', QT_QUICK_BACKEND='software')
from PySide6.QtCore import QPoint, Qt, QUrl
from PySide6.QtGui import QGuiApplication, QFontDatabase
from PySide6.QtQml import QQmlComponent, QQmlEngine
from PySide6.QtQuick import QQuickView
from PySide6.QtTest import QTest

root = Path(__file__).resolve().parents[2]
app = QGuiApplication([])
for font in (root / 'shell/fonts').glob('*.woff'):
    QFontDatabase.addApplicationFont(str(font))
engine = QQmlEngine()
component = QQmlComponent(engine)
component.setData(b'''import QtQuick
import "world/machine.mjs" as M
import "world/header.mjs" as H
Item {
    id: watchScene
    required property string fixture
    property int sample: 1
    property int delay: 0
    property bool showing: true
    property var state: M.snapshots(fixture).slice(0, sample).reduce((s, t) => M.step(s, M.parse(t)), M.empty())
    property var observation: M.watch(state, state.last.time + delay, true)
    property string stamp: exchange.turn ? exchange.turn.utc : ""
    property string cpu: header.sysRows[0][1]
    function layout() { return header.zones() }
    Header { id: header; objectName: "strip"; width: parent ? parent.width - 28 : 0; active: true; world: H.headerAt(621); reading: watchScene.observation }
    Exchange { id: exchange; visible: parent.showing; k: 1; width: 632; height: 472
        machine: M.view(parent.state); reading: parent.observation; running: false }
}''', QUrl.fromLocalFile(str(root / 'shell/WatchTest.qml')))
assert component.isReady(), component.errors()
scene = component.createWithInitialProperties({'fixture': (root / 'tests/model/fixtures/machine.txt').read_text()})
assert scene, component.errors()
QTest.qWait(100)
initial = scene.property('stamp')
assert initial.endswith(' UTC') and scene.property('cpu') == '—'
for prop, value in [('sample', 2), ('delay', 7), ('sample', 3), ('delay', 0), ('showing', False), ('showing', True)]:
    scene.setProperty(prop, value)
    QTest.qWait(50)
    print(prop, value, scene.property('stamp'), scene.property('cpu'))
    if prop == 'sample' and value == 2:
        assert scene.property('stamp') == initial and scene.property('cpu').endswith('%')
    elif scene.property('delay') or not scene.property('showing'):
        assert not scene.property('stamp')
        if scene.property('delay'):
            assert scene.property('cpu') == '—'
    else:
        assert scene.property('stamp') and scene.property('stamp') != initial
# Give the layout a window so Qt actually polishes and places each cell.
view = QQuickView(engine, None)
strip = scene.findChild(type(scene), 'strip')
strip.setParentItem(view.contentItem())
view.show()
for width in (1280, 1440, 1845, 2560):
    view.resize(width, 44)
    QTest.qWait(400)
    zones = json.loads(scene.layout())
    print(width, zones)
    assert zones['avail'] == width - 28
    assert zones['need'] <= zones['avail']
    end = 0
    for key in ('start', 'condition', 'readouts', 'pulse', 'artemis', 'watch', 'system', 'clock'):
        if zones[key] is None:
            assert key in ('pulse', 'watch')
            continue
        x, size = zones[key]
        assert x >= end
        end = x + size
    assert end <= zones['avail']
    # The bell, then the two controls that open programs, stay at every size.
    requests = []
    assert hasattr(strip, 'openTool'), 'the system buttons have no action'
    strip.openTool.connect(requests.append)
    for offset in (41, 71):
        QTest.mouseClick(view, Qt.LeftButton, Qt.NoModifier, QPoint(zones['system'][0] + offset, 15))
    assert requests == ['sound', 'settings'], requests
    strip.openTool.disconnect(requests.append)
    if width >= 1845:
        assert zones['compact'] == 0
view.close()
