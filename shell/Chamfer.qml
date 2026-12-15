// The console's small chamfered box (CSS clip-path: 5 px cut at top-left and bottom-right): a fill
// and a 1 px border that the cut corners clip away (no diagonal line), as Chromium draws it.
import QtQuick
import QtQuick.Shapes

Item {
    id: r
    property color fill: "transparent"
    property color border: "transparent"
    property real cut: 5

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: r.fill
            startX: r.cut; startY: 0
            PathLine { x: r.width; y: 0 }
            PathLine { x: r.width; y: r.height - r.cut }
            PathLine { x: r.width - r.cut; y: r.height }
            PathLine { x: 0; y: r.height }
            PathLine { x: 0; y: r.cut }
            PathLine { x: r.cut; y: 0 }
        }
    }
    // Border: the four straight edges, each stopping where the cut begins.
    Rectangle { x: r.cut; y: 0; width: r.width - r.cut; height: 1; color: r.border }
    Rectangle { x: r.width - 1; y: 0; width: 1; height: r.height - r.cut; color: r.border }
    Rectangle { x: 0; y: r.height - 1; width: r.width - r.cut; height: 1; color: r.border }
    Rectangle { x: 0; y: r.cut; width: 1; height: r.height - r.cut; color: r.border }
}
