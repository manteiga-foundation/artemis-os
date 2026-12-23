// Open work, standing on the Glass (world/work.mjs): each window is its own live picture on a ring
// round the core, the last one used in front and older ones further back. Leaving for the Glass no
// longer hides the work behind names: it steps back, stays recognisable, and one press returns to it.
// Every pane is a still of its own window, taken when the Glass comes into view. A picture asked of a
// window that has just closed ends the shell's whole connection to the compositor (it answers for an
// object it never made), so none is asked for until the windows have been quiet for a moment, and a
// window closing never makes the others' pictures anew (tests/closing.sh).
import QtQuick
import Quickshell
import Quickshell.Wayland
import "Theme.js" as T
import "world/work.mjs" as World

Item {
    id: work
    required property var clients       // `hyprctl clients`, as the rail reads them
    required property var toplevels     // [{ address, wayland }]
    required property var icons         // a window class -> its icon's name
    required property real k
    property real tall: 1
    property bool running: false
    property bool standing: true        // the windows; without them only the core is drawn
    readonly property real t: Math.min(1.25, k) // words keep to reading sizes on a large ring
    property bool still: false
    property bool reducedMotion: false
    property string hot: ""             // the address under the pointer
    signal enter(string address)

    property var screen: [0, 0]          // the screen, in layout pixels
    readonly property var list: World.open(clients, screen)
    readonly property var drawn: standing ? World.shown(list, front) : []
    property string front: ""
    // The ring's own turn, in steps: it moves the shorter way and settles.
    readonly property int goal: Math.max(0, drawn.findIndex(function (w) { return w.address === work.front; }))
    property real at: 0
    onGoalChanged: {
        var n = Math.max(1, drawn.length), d = goal - at;
        d -= n * Math.round(d / n);
        if (reducedMotion || !running) { roll.stop(); at = goal; return; }
        roll.from = at; roll.to = at + d; roll.restart();
    }
    NumberAnimation { id: roll; target: work; property: "at"; duration: 340; easing.type: Easing.OutCubic; onFinished: work.at = work.goal }
    onListChanged: if (!list.some(function (w) { return w.address === work.front; })) front = list.length ? list[0].address : ""
    onRunningChanged: if (running) { front = list.length ? list[0].address : ""; roll.stop(); at = goal; rise.restart(); quiet.restart(); }
    readonly property var places: World.ring(drawn, at, tall)
    readonly property var facing: list.find(function (w) { return w.address === work.front; }) || null

    function step(by) { front = World.turn(list, front, by); }
    function go() { if (front) enter(front); }

    // The core keeps time for itself only while it is in view.
    property real clock: 0
    property int frames: 0
    Timer {
        interval: 33; repeat: true; running: work.running && !work.still && !work.reducedMotion
        onTriggered: { work.clock += 0.033; work.frames++; }
    }
    // The panes step back into place as the Glass comes into view.
    property real arrive: 1
    NumberAnimation { id: rise; target: work; property: "arrive"; from: work.reducedMotion ? 1 : 0; to: 1; duration: 420; easing.type: Easing.OutCubic }

    readonly property real cx: width / 2
    readonly property real cy: height / 2
    Heart {
        z: 50
        width: parent.width; height: parent.height
        y: work.drawn.length ? -58 * work.k * work.tall : 0
        clock: work.clock
        zoom: work.k; radiusScale: 0.82; wireAlpha: 0.5
        light: work.drawn.length > 1 ? 0.8 : 0.9
    }

    readonly property string roll_: list.map(function (w) { return w.address; }).sort().join(" ")
    signal take()
    Timer { id: quiet; interval: 350; onTriggered: if (work.running) work.take() }
    onRoll_Changed: quiet.restart()

    property var panes: ({})
    function pane(address) { return panes[address] || null; }
    // The pane drawn nearest the operator under a point, asked of whoever can test a turned one.
    function under(test) {
        var best = null;
        for (var i = 0; i < places.length; i++) {
            var it = panes[places[i].address];
            if (it && (!best || places[i].depth > best.depth) && test(it)) best = places[i];
        }
        return best ? best.address : "";
    }

    Repeater {
        model: ScriptModel { values: work.drawn.map(function (w) { return w.address; }) }
        Item {
            id: pane
            required property string modelData
            readonly property var w: work.drawn.find(function (x) { return x.address === pane.modelData; }) || null
            readonly property var p: work.places.find(function (x) { return x.address === pane.modelData; }) || null
            readonly property bool inFront: p !== null && p.front
            readonly property bool lit: w !== null && work.hot === w.address
            property string key: ""
            function register() {
                if (key && work.panes[key] === pane) delete work.panes[key];
                key = w ? w.address : "";
                if (key) work.panes[key] = pane;
            }
            onWChanged: register()
            Component.onCompleted: register()
            Component.onDestruction: if (work.panes[key] === pane) delete work.panes[key]

            visible: p !== null
            z: p ? 100 * p.depth : 0
            width: p ? p.w * work.k : 0
            height: p ? p.h * work.k : 0
            x: p ? work.cx + p.x * work.k * (0.86 + 0.14 * work.arrive) - width / 2 : 0
            y: p ? work.cy + (p.y + (1 - work.arrive) * 34) * work.k - height / 2 : 0
            opacity: (p ? lit ? Math.max(0.94, p.light) : p.light : 0) * work.arrive
            transform: Rotation { origin.x: pane.width / 2; origin.y: pane.height / 2; axis { x: 0; y: 1; z: 0 } angle: pane.p ? pane.p.turn : 0 }

            Rectangle { anchors.fill: parent; color: T.bg2 }
            Item {
                anchors.fill: parent; clip: true
            ScreencopyView {
                id: picture
                width: parent.width * (pane.w ? pane.w.whole[0] : 1); height: parent.height * (pane.w ? pane.w.whole[1] : 1)
                live: false
                Connections {
                    target: work
                    function onTake() {
                        var t = work.toplevels.find(function (x) { return x.address === pane.modelData; });
                        if (!t || !t.wayland) return;
                        if (picture.captureSource === t.wayland) picture.captureFrame();
                        else picture.captureSource = t.wayland;
                    }
                }
            }
            }
            // No picture yet, or none to be had: the application's icon stands for it.
            AppMark { anchors.centerIn: parent; visible: !picture.hasContent; size: 30 * work.k; icon: pane.w ? work.icons[pane.w.app] || "" : ""; tone: T.mist }
            // Night falls on what stands further back.
            Rectangle { anchors.fill: parent; color: T.a(T.bg, pane.p && !pane.lit ? 0.44 * (1 - pane.p.depth) : 0) }

            Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border.width: pane.inFront ? 1.4 : 1; border.color: pane.inFront || pane.lit ? T.a(T.frost, 0.95) : T.a(T.azure, 0.75) }
            Glow {
                visible: pane.inFront
                anchors.horizontalCenter: parent.horizontalCenter
                y: -3; width: Math.min(120 * work.k, parent.width * 0.55); height: 2
                glow: T.a(T.neon, 0.8); blur: 0.8; blurMax: 14; pad: 12
                Rectangle { anchors.fill: parent; color: T.neon }
            }
            AppMark {
                visible: picture.hasContent && !pane.inFront
                x: 5 * work.k; y: parent.height - size - 5 * work.k; size: 15 * work.k
                icon: pane.w ? work.icons[pane.w.app] || "" : ""; tone: T.frost
            }
        }
    }

    component Words: Text {
        anchors.horizontalCenter: parent.horizontalCenter
        renderType: Text.CurveRendering; textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
        font.family: T.font; color: T.white
    }
    // What stands in front, in words: its name, where it is, and how to go.
    Item {
        z: 120
        anchors.horizontalCenter: parent.horizontalCenter
        y: work.cy + (90 * work.tall + 98) * work.k
        width: 420 * work.k; height: 44 * work.k
        opacity: work.arrive
        Words {
            id: title
            width: parent.width
            text: work.facing && work.drawn.length ? work.facing.title : ""
            font.pixelSize: Math.round(16 * work.t); font.weight: 600
        }
        Words {
            y: 24 * work.t
            visible: work.drawn.length > 0
            text: !work.facing ? "" : work.facing.place + "   //   " + (work.list.length > 1 ? (work.list.findIndex(function (w) { return w.address === work.front; }) + 1) + " OF " + work.list.length : "THE ONLY WINDOW")
            font.family: T.mono; font.pixelSize: Math.round(11 * work.t); font.letterSpacing: 0.8; color: T.steel.sky
        }
    }
    function report() {
        return { front: front, windows: list.map(function (w) { return w.address; }), drawn: drawn.length,
                 pictured: drawn.filter(function (w) { return work.panes[w.address] !== undefined; }).length, title: title.text };
    }
}
