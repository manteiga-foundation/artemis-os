// The curved glass: a concave display seen head-on. Its sides are arcs of one large circle, its
// top and bottom sag toward a notch at the centre; inside, the rings of the reticle round the
// hologram, rulers, brackets and the small instrument marks. The geometry is the Quantum Ready
// Labs glass's own (web/src/glass/frame.ts there), drawn in the same fixed space of 1344 x 756
// and scaled as a whole by whoever holds it; its corners are cut, not rounded, as every frame of
// this desktop. In a room taller than the glass's own shape it is drawn out upward and downward
// by `f` (the ring stays a circle). Static: nothing here moves.
import QtQuick
import QtQuick.Shapes
import "Theme.js" as T

Item {
    id: b
    width: 1344; height: 756
    readonly property real cx: 672
    readonly property real cy: 378
    property color line: T.sky
    property color dim: T.azure
    property color ink: T.frost

    // How far the glass is drawn out above and below its horizon, and a height so drawn.
    property real f: 1
    function at(y) { return cy + (y - cy) * f; }
    // A path of the glass's own shape, drawn out: every height moves away from the horizon, and
    // the great arcs of the sides flatten so they bow out no further than before.
    function tall(path) {
        var arity = { M: 2, L: 2, C: 6, Q: 4, A: 7, V: 1, H: 1, Z: 0 };
        var tok = path.match(/[MLCQAVHZ]|-?\d+(?:\.\d+)?/g), out = "", i = 0;
        while (i < tok.length) {
            var c = tok[i++], n = arity[c], a = [];
            for (var j = 0; j < n; j++) a.push(parseFloat(tok[i++]));
            if (c === "A") { a[0] *= f * f; a[1] *= f * f; a[6] = at(a[6]); }
            else if (c === "V") a[0] = at(a[0]);
            else if (c !== "H") for (var q = 1; q < n; q += 2) a[q] = at(a[q]);
            // An arc's two flags are written as bare digits: "1.00" reads as a flag and a number.
            out += c + a.map(function (v, at) { return c === "A" && at >= 2 && at <= 4 ? String(Math.round(v)) : v.toFixed(2); }).join(" ") + " ";
        }
        return out;
    }

    // Mirrors: about the bezel's axis (x = 671.5) and about the reticle's (x = 672).
    function mx(x) { return 1343 - x; }
    function mc(x) { return 1344 - x; }
    function n1(n) { return n.toFixed(1); }

    readonly property string outer: tall(
        "M567,124 L776,124 C786,124 790,110 798,110 Q1003,101 1208,70 L1222,71 L1242,93 " +
        "A769 769 0 0 1 1239,672 L1222,686.5 L1208,687 Q1003,656 798,646 C790,646 786,633 776,633 " +
        "L567,633 C557,633 553,646 545,646 Q340,656 135,687 L121,686.5 L104,672 " +
        "A769 769 0 0 1 101,93 L121,71 L135,70 Q340,101 545,110 C553,110 557,124 567,124 Z")
    readonly property string innerL: tall(
        "M574,137.5 L567,137.5 C557,137.5 553,119.5 545,119.5 Q340,110 138,79.5 L126,80.5 L110.5,98 " +
        "A759.5 759.5 0 0 0 112,665 L126,677.5 L138,678 Q340,647 545,636.5 C553,636.5 557,619 567,619 L574,619")
    readonly property string innerR: tall(
        "M769,137.5 L776,137.5 C786,137.5 790,119.5 798,119.5 Q1003,110 1205,79.5 L1217,80.5 L1232.5,98 " +
        "A759.5 759.5 0 0 1 1231,665 L1217,677.5 L1205,678 Q1003,647 798,636.5 C790,636.5 786,619 776,619 L769,619")
    readonly property string inner:
        innerL + tall(" L769,619 L776,619 C786,619 790,636.5 798,636.5 Q1003,647 1205,678 L1217,677.5 L1231,665 " +
        "A759.5 759.5 0 0 0 1232.5,98 L1217,80.5 L1205,79.5 Q1003,110 798,119.5 C790,119.5 786,137.5 776,137.5 L769,137.5 Z")

    // Rulers closing the inner edge at top and bottom, and the index ticks outside the glass.
    readonly property string rulers: {
        var d = tall("M672,93 V107 M672,650 V663 ");
        for (var i = 0; i <= 24; i++) {
            var x = 584 + i * (176 / 24), half = i === 12 ? 8 : i % 4 === 0 ? 5 : 3;
            d += "M" + n1(x) + "," + n1(at(138.5) - half) + " v" + half * 2 + " M" + n1(x) + "," + n1(at(616.5) - half) + " v" + half * 2 + " ";
        }
        return d;
    }
    // On the bezel's sides: a stem along the curve, ticks toward the screen.
    readonly property real stemR: 745.5 * f * f
    function stem(y) { return 71.5 + stemR - Math.sqrt(stemR * stemR - (y - cy) * (y - cy)); }
    readonly property string stems:
        "M" + n1(stem(at(222))) + "," + n1(at(222)) + " A" + n1(stemR) + " " + n1(stemR) + " 0 0 0 " + n1(stem(at(540))) + "," + n1(at(540)) + " " +
        "M" + n1(mx(stem(at(222)))) + "," + n1(at(222)) + " A" + n1(stemR) + " " + n1(stemR) + " 0 0 1 " + n1(mx(stem(at(540)))) + "," + n1(at(540))
    readonly property string sideTicks: {
        var d = "";
        for (var i = 0, y = at(262); y <= at(496); y += 7.8, i++) {
            var x0 = stem(y) + 4, x1 = x0 + (i % 5 === 0 ? 8 : 4.5);
            d += "M" + n1(x0) + "," + n1(y) + " L" + n1(x1) + "," + n1(y) + " M" + n1(mx(x0)) + "," + n1(y) + " L" + n1(mx(x1)) + "," + n1(y) + " ";
        }
        return d;
    }

    // The reticle: the big ring in pieces (lit along the horizon, gone toward the poles), a slim
    // glass handle on it at each side, ticks inside the handle, the horizon's stubs and chevrons.
    readonly property real r1: 333.5
    readonly property real r2: 322.3
    readonly property real r3: 312
    function on(r, y) { return cx - Math.sqrt(r * r - (y - cy) * (y - cy)); }
    function ringPiece(y0, y1) {
        return "M" + n1(on(r1, y0)) + "," + n1(y0) + " A" + r1 + " " + r1 + " 0 0 0 " + n1(on(r1, y1)) + "," + n1(y1) + " " +
               "M" + n1(mc(on(r1, y0))) + "," + n1(y0) + " A" + r1 + " " + r1 + " 0 0 1 " + n1(mc(on(r1, y1))) + "," + n1(y1) + " ";
    }
    function tube(m, s) {
        var a = on(r2, 281);
        return "M" + n1(m(347)) + ",277.5 L" + n1(m(360)) + ",276.8 Q" + n1(m(a)) + ",277 " + n1(m(a)) + ",281 A" + r2 + " " + r2 + " 0 0 " + s + " " + n1(m(a)) + ",475 " +
               "Q" + n1(m(a)) + ",479 " + n1(m(360)) + ",479.2 L" + n1(m(347)) + ",478.5 ";
    }
    function same(x) { return x; }
    readonly property string tubes: tube(same, 0) + tube(mc, 1)
    readonly property string tubeFills:
        tube(same, 0) + "L" + n1(on(r1, 478.5)) + ",478.5 A" + r1 + " " + r1 + " 0 0 1 " + n1(on(r1, 277.5)) + ",277.5 Z " +
        tube(mc, 1) + "L" + n1(mc(on(r1, 478.5))) + ",478.5 A" + r1 + " " + r1 + " 0 0 0 " + n1(mc(on(r1, 277.5))) + ",277.5 Z"
    readonly property string handleTicks: {
        var d = "";
        for (var i = -15; i <= 15; i++) {
            if (i === 0) continue;
            var phi = i * 1.36 * Math.PI / 180, len = i % 5 === 0 ? 12 : 6;
            var x0 = cx - r3 * Math.cos(phi), x1 = cx - (r3 - len) * Math.cos(phi), y0 = cy + r3 * Math.sin(phi), y1 = cy + (r3 - len) * Math.sin(phi);
            d += "M" + n1(x0) + "," + n1(y0) + " L" + n1(x1) + "," + n1(y1) + " M" + n1(mc(x0)) + "," + n1(y0) + " L" + n1(mc(x1)) + "," + n1(y1) + " ";
        }
        return d + "M341,378 H372 M" + mc(341) + ",378 H" + mc(372);
    }
    function tri(x, dir) { return "M" + x + "," + (cy - 2.6) + " L" + (x + 4 * dir) + "," + cy + " L" + x + "," + (cy + 2.6) + " Z "; }
    readonly property string chevrons: tri(386, -1) + tri(394, -1) + tri(948, 1) + tri(955, 1) + tri(962, 1)

    // Chamfered runs that leave the inner edge and end in a dot; the screen's corner brackets;
    // the pointers between the ring's heads and the tags; a bar code.
    readonly property string runs: tall(
        "M337,105 L353,117.5 L461,125 M" + mx(337) + ",105 L" + mx(353) + ",117.5 L881,125 " +
        "M273,658 L293,645 L405,635 M" + mx(273) + ",658 L" + mx(293) + ",645 L1013,642 " +
        "M365.4,138.8 L271,130.6 M979.6,138.8 L1071,130.6")
    readonly property string brackets: tall(
        "M124,104 V97 L127,94 L137,95 M" + mx(124) + ",104 V97 L" + mx(127) + ",94 L" + mx(137) + ",95 " +
        "M124,654 V661 L127,664 L137,663 M" + mx(124) + ",654 V661 L" + mx(127) + ",664 L" + mx(137) + ",663")
    readonly property string barcode: {
        var d = "", seed = 5;
        function r() { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648; }
        for (var x = 947; x < 1002; ) { d += "M" + n1(x) + "," + n1(at(631)) + " v14 "; x += 1.5 + r() * 2.5; }
        return d;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // The light the glass sheds round its edge, the screen's own faint tint, the glass itself.
        ShapePath { strokeWidth: 6; strokeColor: T.a(b.dim, 0.1); fillColor: "transparent"; PathSvg { path: b.outer } }
        ShapePath { strokeWidth: -1; fillColor: T.a(T.base, 0.07); PathSvg { path: b.inner } }
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: b.at(70); x2: 0; y2: b.at(687)
                GradientStop { position: 0; color: T.a(b.line, 0.16) }
                GradientStop { position: 0.5; color: T.a(b.line, 0.05) }
                GradientStop { position: 1; color: T.a(b.line, 0.16) }
            }
            PathSvg { path: b.outer + " " + b.inner }
        }
        ShapePath { strokeWidth: 1.25; strokeColor: T.a(b.line, 0.75); fillColor: "transparent"; PathSvg { path: b.outer } }
        ShapePath { strokeWidth: 1; strokeColor: T.a(b.dim, 0.8); fillColor: "transparent"; PathSvg { path: b.innerL + " " + b.innerR } }
        ShapePath { strokeWidth: 0.9; strokeColor: T.a(b.line, 0.7); fillColor: "transparent"; PathSvg { path: b.rulers } }
        ShapePath { strokeWidth: 1; strokeColor: T.a(b.line, 0.75); fillColor: "transparent"; PathSvg { path: b.stems } }
        ShapePath { strokeWidth: 0.8; strokeColor: T.a(b.line, 0.5); fillColor: "transparent"; PathSvg { path: b.sideTicks } }
        // The ring, in pieces.
        ShapePath { strokeWidth: 1; strokeColor: T.a(b.line, 0.14); fillColor: "transparent"; PathSvg { path: b.ringPiece(Math.max(b.cy - b.r1 + 4, b.at(122)), 180) + b.ringPiece(576, Math.min(b.cy + b.r1 - 4, b.at(634))) } }
        ShapePath { strokeWidth: 1; strokeColor: T.a(b.line, 0.38); fillColor: "transparent"; PathSvg { path: b.ringPiece(180, 277.5) + b.ringPiece(478.5, 576) } }
        ShapePath { strokeWidth: -1; fillColor: T.a(b.line, 0.1); PathSvg { path: b.tubeFills } }
        ShapePath { strokeWidth: 1; strokeColor: T.a(b.line, 0.7); fillColor: "transparent"; PathSvg { path: b.tubes } }
        ShapePath { strokeWidth: 0.8; strokeColor: T.a(b.line, 0.5); fillColor: "transparent"; PathSvg { path: b.handleTicks } }
        ShapePath { strokeWidth: -1; fillColor: T.a(b.line, 0.7); PathSvg { path: b.chevrons } }
        ShapePath { strokeWidth: 1; strokeColor: T.a(b.line, 0.7); fillColor: "transparent"; PathSvg { path: b.runs } }
        ShapePath { strokeWidth: 1.4; strokeColor: T.a(b.line, 0.9); fillColor: "transparent"; PathSvg { path: b.brackets } }
        ShapePath { strokeWidth: 0.9; strokeColor: T.a(b.line, 0.75); fillColor: "transparent"; PathSvg { path: b.barcode } }
    }

    // Lit, in white neon: the ring along the horizon, the bars in the notches, the horizon's mark
    // through the bezel at each side.
    Glow {
        anchors.fill: parent
        glow: T.a(T.neon, 0.7); blur: 0.9; blurMax: 14; pad: 0
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: 1.7; strokeColor: T.a(b.ink, 0.95); fillColor: "transparent"; PathSvg { path: b.ringPiece(277.5, 478.5) } }
            ShapePath { strokeWidth: 1.3; strokeColor: T.a(T.neon, 0.9); fillColor: "transparent"; PathSvg { path: "M86,378 H112 M" + b.mx(86) + ",378 H" + b.mx(112) } }
        }
        Repeater {
            model: [b.at(124), b.at(632.6)]
            Rectangle {
                required property real modelData
                x: 642; y: modelData - 1.4; width: 60; height: 2.8
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: T.a(T.neon, 0) }
                    GradientStop { position: 0.3; color: T.neon }
                    GradientStop { position: 0.7; color: T.neon }
                    GradientStop { position: 1; color: T.a(T.neon, 0) }
                }
            }
        }
    }

    // Dots where the runs and stems end; rings at the stems' heads and the pointers' tails.
    component Dot: Rectangle {
        property real at: 0
        property real on: 0
        property real r: 1.8
        property bool hollow: false
        x: at - r; y: on - r; width: 2 * r; height: 2 * r; radius: r
        antialiasing: true
        color: hollow ? "transparent" : T.a(b.line, 0.9)
        border.width: hollow ? 0.9 : 0; border.color: T.a(b.line, 0.85)
    }
    Dot { at: 461; on: b.at(125) } Dot { at: 881; on: b.at(125) } Dot { at: 405; on: b.at(635) } Dot { at: 1013; on: b.at(642) }
    Dot { at: b.stem(b.at(222)); on: b.at(222) } Dot { at: b.stem(b.at(540)); on: b.at(540) } Dot { at: b.mx(b.stem(b.at(222))); on: b.at(222) } Dot { at: b.mx(b.stem(b.at(540))); on: b.at(540) }
    Dot { at: b.stem(b.at(208)) + 1; on: b.at(208); r: 2.6; hollow: true } Dot { at: b.stem(b.at(553)) + 1; on: b.at(553); r: 2.6; hollow: true }
    Dot { at: b.mx(b.stem(b.at(208)) + 1); on: b.at(208); r: 2.6; hollow: true } Dot { at: b.mx(b.stem(b.at(553)) + 1); on: b.at(553); r: 2.6; hollow: true }
    Dot { at: 368; on: b.at(139); r: 2.6; hollow: true } Dot { at: 977; on: b.at(139); r: 2.6; hollow: true }
    Dot { at: 403; on: 378; r: 1 } Dot { at: 940; on: 378; r: 1 }
}
