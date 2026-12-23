// A window seen from the rail: while the pointer rests on its place there, the window itself is
// shown above it, live and small, with its name and what can be done to it (minimise or restore,
// maximise or put back, close). What it says is world/windows.mjs `preview`.
import QtQuick
import Quickshell.Wayland
import "Theme.js" as T

Item {
    id: pv
    property var info: null         // the window's title, line and actions; null when there is none
    property var source: null       // the window, as the compositor hands it over to be shown
    property var size: [16, 10]     // its own size, for the picture's shape
    signal act(string id)

    readonly property int pad: 12
    readonly property real fit: Math.min(300 / Math.max(1, size[0]), 190 / Math.max(1, size[1]))
    readonly property int picW: Math.max(40, Math.round(size[0] * fit))
    readonly property int picH: Math.max(40, Math.round(size[1] * fit))
    readonly property int innerW: Math.max(252, picW)
    readonly property int picX: pad + Math.round((innerW - picW) / 2)
    readonly property int picY: pad + 34
    readonly property int rowY: picY + picH + 10
    readonly property var actions: info ? info.actions : []
    readonly property real buttonW: (innerW - 6 * (Math.max(1, actions.length) - 1)) / Math.max(1, actions.length)
    readonly property bool hasPicture: copy.hasContent
    width: innerW + 2 * pad
    height: rowY + 26 + pad + 6     // the last 6: clear space above the rail

    // An action changes the window's size or place, and a picture taken of it meanwhile can end
    // as a failure: the last one is held until the window has settled.
    property bool paused: false
    Timer { id: resume; interval: 900; onTriggered: pv.paused = false }
    function press(id) {
        paused = true;
        resume.restart();
        act(id);
    }

    // Where an action's button is, from the panel's own corner.
    function spot(id) {
        for (var i = 0; i < actions.length; i++) if (actions[i].id === id) return [pad + i * (buttonW + 6) + buttonW / 2, rowY + 13];
        return null;
    }

    component Label: Text {
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        font.family: T.font; font.pixelSize: 11; font.weight: 600
        color: T.mist
    }

    Chamfer { width: parent.width; height: parent.height - 6; cut: 10; fill: T.a(T.deep, 0.97); border: T.a(T.azure, 0.8) }
    Rectangle { x: parent.width - 32; y: 0; width: 32; height: 2; color: T.mist }

    Label {
        x: pv.pad; y: pv.pad - 2; width: pv.innerW
        elide: Text.ElideRight
        text: pv.info ? pv.info.title : ""
        font.pixelSize: 12; color: T.white
    }
    Label {
        x: pv.pad; y: pv.pad + 15; width: pv.innerW
        elide: Text.ElideRight
        text: pv.info ? pv.info.line : ""
        font.pixelSize: 8; font.letterSpacing: 1.6
        color: pv.info && pv.info.held ? T.steel.sky : T.sky
    }

    // The window itself, taken again twice a second. Never `live`: that asks for a picture at every
    // refresh, and one asked of a window as it closes ends the shell's connection (Work.qml).
    Rectangle { x: pv.picX - 1; y: pv.picY - 1; width: pv.picW + 2; height: pv.picH + 2; color: "#000000"; border.width: 1; border.color: T.a(T.azure, 0.6) }
    ScreencopyView {
        id: copy
        x: pv.picX; y: pv.picY; width: pv.picW; height: pv.picH
        captureSource: pv.source
        live: false
    }
    Timer { interval: 500; repeat: true; running: pv.source !== null && !pv.paused && pv.visible; onTriggered: if (copy.hasContent) copy.captureFrame() }

    Repeater {
        model: pv.actions
        Item {
            id: b
            required property var modelData
            required property int index
            x: pv.pad + index * (pv.buttonW + 6); y: pv.rowY
            width: pv.buttonW; height: 26
            Chamfer {
                anchors.fill: parent; cut: 5
                fill: T.a(T.base, bm.containsMouse ? 0.55 : 0.2)
                border: T.a(bm.containsMouse ? T.frost : T.azure, bm.containsMouse ? 1 : 0.7)
            }
            Label {
                anchors.centerIn: parent
                text: b.modelData.label
                font.pixelSize: 9; font.letterSpacing: 1.4
                color: bm.containsMouse ? T.white : T.mist
            }
            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pv.press(b.modelData.id) }
        }
    }
}
