// An icon from Icons.js drawn as vector shapes at any size, in one colour.
import QtQuick
import QtQuick.Shapes
import "Icons.js" as I

Item {
    id: r
    property string name
    property color color: "white"
    readonly property var def: I.icons[name] || I.icons.cog // an unknown name draws the cog, never an error
    readonly property real k: Math.min(width / def.w, height / def.h)
    // Multisampled at the icon's own size (a layer on the 512-unit shape, scaled down, aliased).
    layer.enabled: true
    layer.samples: 8

    Shape {
        width: r.def.w
        height: r.def.h
        x: (r.width - r.def.w * r.k) / 2
        y: (r.height - r.def.h * r.k) / 2
        transform: Scale { xScale: r.k; yScale: r.k }
        // The curve renderer filled overlapping sub-paths wrongly (the radar dish came out bent,
        // nonzero rule or not); the geometry renderer with 4x multisampling draws them as SVG does.
        preferredRendererType: Shape.GeometryRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: r.color
            fillRule: ShapePath.WindingFill // SVG's default (nonzero); Qt's default is odd-even
            PathSvg { path: r.def.fill }
        }
        ShapePath {
            strokeWidth: r.def.strokeWidth || 0
            strokeColor: r.def.stroke ? r.color : "transparent"
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: r.def.stroke || "M0 0" }
        }
    }
}
