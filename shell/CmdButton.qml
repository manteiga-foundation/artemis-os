// One command button (CommandCard.tsx CommandButton + styles.css .cmd-btn), 70 x 70: the Arwes
// octagon frame (two cut corners), icon with glow, key letter, the autopilot's level pips.
import QtQuick
import QtQuick.Shapes
import "Theme.js" as T

Reveal {
    id: b
    property string key
    property string name
    property string hint
    property bool pips: false
    property int level: 0
    property bool isActive: false
    readonly property bool hovered: mouse.containsMouse
    signal hover(var cmd)

    flicker: true
    width: 70
    height: 70

    readonly property color bgColor: isActive ? T.a(T.sky, 0.5) : hovered ? T.a(T.royal, 0.42) : T.a(T.base, 0.28)
    readonly property color lineColor: isActive ? T.frost : hovered ? T.mist : T.a(T.azure, 0.8)
    readonly property color iconColor: hovered || isActive ? T.white : T.sky
    property real draw: b.p

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: b.bgColor
            Behavior on fillColor { ColorAnimation { duration: 150 } }
            PathSvg { path: "M 0.5,9.5 l 9,-9 H 69.5 V 60.5 l -9,9 H 0.5 Z" }
        }
        ShapePath {
            strokeColor: b.lineColor; strokeWidth: 1; fillColor: "transparent"
            strokeStyle: ShapePath.DashLine; dashPattern: [133, 133]; dashOffset: 133 * (1 - b.draw)
            PathSvg { path: "M 0.5,9.5 l 9,-9 H 69.5 V 60.5" }
        }
        ShapePath {
            strokeColor: b.lineColor; strokeWidth: 1; fillColor: "transparent"
            strokeStyle: ShapePath.DashLine; dashPattern: [133, 133]; dashOffset: 133 * (1 - b.draw)
            PathSvg { path: "M 69.5,60.5 l -9,9 H 0.5 V 9.5" }
        }
    }

    Glow {
        width: 34; height: 34
        x: 18; y: b.pips ? 14 : 18
        glow: T.a(T.azure, 0.7); blur: 0.6; blurMax: 16
        Icon { anchors.fill: parent; name: b.key; color: b.iconColor }
    }

    Row {
        visible: b.pips
        spacing: 3
        x: 23; y: 57
        Repeater {
            model: 3
            Rectangle {
                width: 6; height: 6
                color: index < b.level ? T.white : "transparent"
                border.width: 1
                border.color: index < b.level ? T.white : T.a(T.sky, 0.7)
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        text: b.key
        renderType: Text.NativeRendering
        x: 70 - 7 - width; y: 70 - 5 - height
        font.family: T.mono; font.pixelSize: 11; font.weight: 500
        color: T.mist
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: b.hover(containsMouse ? b : null)
    }
}
