// The Artemis mark: the console's hexagon and its core, with a soft glow.
import QtQuick
import QtQuick.Shapes
import "Theme.js" as T

Glow {
    id: mk
    property real size: 18
    property color ink: T.sky
    width: size; height: size
    glow: T.a(T.azure, 0.8); blur: 0.6; blurMax: 12
    Shape {
        width: 32; height: 32
        transform: Scale { xScale: mk.size / 32; yScale: mk.size / 32 }
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: mk.ink; strokeWidth: 1.5; fillColor: "transparent"; PathSvg { path: "M16 2 L28 9 V23 L16 30 L4 23 V9 Z" } }
        ShapePath { strokeColor: Qt.rgba(mk.ink.r, mk.ink.g, mk.ink.b, 0.55); strokeWidth: 0.8; fillColor: "transparent"; PathSvg { path: "M16 2 V16 M16 16 L28 9 M16 16 L4 9 M16 16 V30" } }
        ShapePath { strokeWidth: -1; fillColor: mk.ink; PathSvg { path: "M13 16 A3 3 0 1 0 19 16 A3 3 0 1 0 13 16 Z" } }
    }
}
