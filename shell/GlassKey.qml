// Edge-lit glass for the desktop controls. The diagonal facets belong to
// the drawn face, not the hit area: Glass still projects the full parent.
import QtQuick
import QtQuick.Shapes
import "Theme.js" as T

Item {
    id: face
    property real cut: 6
    property bool selected: false
    property bool hovered: false
    property bool quiet: false
    property bool caution: false
    property bool armed: false
    readonly property color tone: armed ? T.alert : caution ? T.views.page.sky : quiet ? T.steel.sky : T.ice
    readonly property color ground: armed ? T.views.page.deep : quiet ? T.steel.deep : T.bg2
    readonly property real light: armed ? 0.48 : hovered ? 0.39 : selected ? 0.36 : caution ? 0.135 : quiet ? 0.075 : 0.085
    readonly property string edge: 'M' + cut + ',0.5 H' + (width - 0.5) + ' V' + (height - cut) + ' L' + (width - cut) + ',' + (height - 0.5) + ' H0.5 V' + cut + ' Z'
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: T.a(face.tone, face.armed || face.hovered ? 1 : face.selected ? 0.83 : 0.44)
            strokeWidth: 1
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: face.width; y2: face.height
                GradientStop { position: 0; color: T.mix(face.ground, face.tone, face.light + 0.075) }
                GradientStop { position: 0.42; color: T.mix(face.ground, face.tone, face.light * 0.82) }
                GradientStop { position: 0.78; color: T.mix(face.ground, face.tone, face.light) }
                GradientStop { position: 1; color: T.mix(face.ground, face.tone, face.light + 0.15) }
            }
            PathSvg { path: face.edge }
        }
        ShapePath {
            strokeWidth: 3; strokeColor: T.a(face.tone, face.selected || face.hovered ? 0.14 : 0.05)
            fillColor: "transparent"
            PathSvg { path: face.edge }
        }
    }
    Glow {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(40, parent.width * 0.5); height: 1.5
        visible: face.selected || face.armed
        glow: face.armed ? T.alert : T.ice; blurMax: 9; pad: 10
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.32; color: face.armed ? T.alert : T.neon }
                GradientStop { position: 0.68; color: face.armed ? T.alert : T.neon }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }
}
