// A panel's frame: a rectangle with any of its corners cut on the diagonal, a fill, and a 1 px
// line that follows the cuts.
import QtQuick
import QtQuick.Shapes

Item {
    id: f
    property color fill: "transparent"
    property color line: "transparent"
    property real tl: 0
    property real tr: 0
    property real br: 0
    property real bl: 0
    readonly property var outline: {
        var o = 0.5, w = width - 0.5, h = height - 0.5, pts = [];
        function add(x, y) {
            var n = pts.length;
            if (!n || pts[n - 1].x !== x || pts[n - 1].y !== y) pts.push(Qt.point(x, y));
        }
        add(o + tl, o); add(w - tr, o); add(w, o + tr); add(w, h - br); add(w - br, h);
        add(o + bl, h); add(o, h - bl); add(o, o + tl); add(o + tl, o);
        return pts;
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: f.line; strokeWidth: 1; fillColor: f.fill
            PathPolyline { path: f.outline }
        }
    }
}
