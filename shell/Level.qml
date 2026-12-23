// The level just changed by a key: volume or brightness, for a moment, above the rail.
import QtQuick
import "Theme.js" as T

Item {
    id: l
    property string what: "sound"       // sound, silent, light
    property real share: 0
    property bool shown: false
    width: 300; height: 44
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 140 } }
    readonly property int figure: Math.round(100 * share)
    Frame { anchors.fill: parent; fill: T.a(T.bg2, 0.97); line: T.a(T.azure, 0.75); br: 10 }
    Icon { x: 16; y: 13; width: 18; height: 18; name: l.what === "light" ? "displays" : "speaker"; color: l.what === "silent" ? T.steel.azure : T.mist }
    Repeater {
        model: 20
        Rectangle {
            required property int index
            x: 48 + index * 9; y: 15; width: 6; height: 14
            color: l.what !== "silent" && index < Math.round(20 * Math.min(1, l.share)) ? T.mist : "transparent"
            border.width: 1; border.color: T.a(T.azure, l.what === "silent" ? 0.3 : 0.55)
        }
    }
    Text {
        textFormat: Text.PlainText
        anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
        text: l.what === "silent" ? "MUTE" : String(l.figure)
        renderType: Text.NativeRendering; font.family: T.mono; font.pixelSize: 12; font.weight: 500; color: T.white
    }
}
