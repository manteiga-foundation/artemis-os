// The Glass: the desktop itself, a curved display of this machine under every window. In the
// middle a simulated exchange with Artemis, the process island or the open work (Work.qml); in the left wing what it is doing (processor,
// memory and storage, network); in the right wing what is at hand (the applications installed,
// actions on the machine, its doors and who is signed in). Everything shown is the computer's
// own: shell/collect.sh prints a snapshot of it every two seconds while the Glass is in view,
// world/machine.mjs turns the snapshots into what is drawn, and this file decides nothing.
// The curved frame is Bezel.qml, drawn in a fixed space of 1344 x 756 and scaled to the screen;
// each wing is a flat panel turned about its outer edge, so it recedes toward the centre as the
// glass does. Under a window the Glass rests: no motion, no frame rendered, and the collector keeps
// only a slow, light pace for the header's watch.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "Theme.js" as T
import "world/machine.mjs" as Machine
import "world/work.mjs" as WorkWorld
import "world/dialogue.mjs" as Dialogue

Item {
    id: g
    property bool active: true
    property bool live: true
    property bool still: false
    property real headroom: 46          // the header's band, which the Glass leaves clear
    property real footroom: 0           // and the rail's, at the bottom

    // The stage's scale and where its origin falls: the bezel (1251 x 617 of the 1344 x 756
    // stage, centred on 671.5, 378.5) fills the room under the header.
    readonly property real margin: 16
    readonly property real k: Math.max(0.2, Math.min((width - 2 * margin) / 1251, (height - headroom - footroom - 2 * margin) / 617))
    readonly property real ox: width / 2 - 671.5 * k
    readonly property real oy: headroom + (height - headroom - footroom) / 2 - 378.5 * k
    // In a room taller than the glass's own shape it is drawn out above and below its horizon,
    // by up to a third (Bezel.qml `f`); a height of the stage so drawn.
    readonly property real f: Math.max(1, Math.min(1.32, (height - headroom - footroom - 2 * margin) / (617 * k)))
    function tallY(y) { return 378 + (y - 378) * f; }
    // A wing is turned about its outer edge by `tilt` degrees, so it recedes toward the centre
    // with the slope of the glass's own edge, and drawn a tenth narrower to end before the ring.
    readonly property real tilt: 20
    readonly property real narrow: 0.9

    // --- The machine ---------------------------------------------------------------------------
    property var state: Machine.empty()
    // What is drawn follows the machine only while the Glass is in view; under a window it keeps the
    // last picture. `brief` never stops: the header's watch reads it (world/local.mjs).
    property var seen: state
    readonly property var v: Machine.view(seen)
    readonly property var brief: live ? v : Machine.view(state)
    onStateChanged: if (live) seen = state
    property real now: Date.now() / 1000
    readonly property var reading: Machine.watch(state, now, active)
    Timer {
        interval: g.live ? 1000 : 5000; repeat: true; running: g.active
        onTriggered: g.now = Date.now() / 1000
    }
    readonly property string collectPath: Qt.resolvedUrl("collect.sh").toString().replace(/^file:\/\//, "")
    component Collector: Process {
        id: collector
        property var lines: []
        stdout: SplitParser {
            onRead: line => {
                if (line !== "@@ end") { collector.lines.push(line); return; }
                g.now = Date.now() / 1000;
                g.state = Machine.step(g.state, Machine.parse(collector.lines.join("\n")));
                collector.lines = [];
            }
        }
        onRunningChanged: if (!running) lines = []
    }
    Collector { running: g.active && g.live && !g.deaf; command: ["bash", g.collectPath, "2"] }
    Collector { running: g.active && !g.live && !g.deaf; command: ["bash", g.collectPath, "10", "light"] }
    property bool deaf: false           // under test: the collector stopped, to see what a gap looks like

    // The applications installed, and opening one.
    readonly property alias launcher: appLauncher
    AppLauncher { id: appLauncher }
    readonly property var apps: Machine.shortcuts(appLauncher.apps)
    signal browseApps()
    readonly property string opened: appLauncher.opened
    function open(id) { appLauncher.open(id); }

    // Actions on the machine. One that ends the session is pressed twice: the first press arms
    // it, in gold, for a few seconds.
    property string armed: ""
    property string done: ""
    property bool dry: false            // under test: what would end the session is recorded, not run
    Timer { id: disarm; interval: 3500; onTriggered: g.armed = "" }
    function act(id) {
        var a = Machine.ACTIONS.find(function (x) { return x.id === id; });
        if (!a) return;
        if (a.confirm && armed !== id) { armed = id; disarm.restart(); return; }
        if (a.confirm) { sessionAction(id); return; }
        armed = "";
        done = id;
        Quickshell.execDetached({ command: a.command, environment: appLauncher.surroundings });
    }
    // Start and the Glass confirm independently. Never inherit a first click
    // from the other surface; only the fixed session commands are eligible.
    function sessionAction(id) {
        var a = Machine.ACTIONS.find(function (x) { return x.confirm && x.id === id; });
        if (!a && id !== "lock") return;
        armed = "";
        done = id;
        if (!dry) Quickshell.execDetached(a ? a.command : ["artemis-lock"]);
    }

    // Where something is, for the checks: a process, a door or a peer in the hologram, an
    // application, an action, a wing.
    property var spots: ({})
    function spot(key) {
        var it = spots[key];
        if (it) {
            var p = it.mapToItem(g, it.width / 2, it.height / 2);
            return Math.round(p.x) + " " + Math.round(p.y);
        }
        if (key.indexOf("work:") === 0) {
            var pane = work.pane(key.slice(5));
            if (!pane) return "";
            var q = pane.mapToItem(g, pane.width / 2, pane.height / 2);
            return Math.round(q.x) + " " + Math.round(q.y);
        }
        var c = core.spot(key);
        return Math.round(core.x + c.x) + " " + Math.round(core.y + c.y);
    }
    function onStage(x, y) { return [Math.round(ox + x * k), Math.round(oy + y * k)]; }
    function report() {
        return {
            live: live, frames: core.frames + exchange.frames + work.frames, snapshots: state.n, ready: v.ready, scale: Math.round(k * 1000) / 1000,
            mode: mode, dialogue: simulation ? exchange.report() : null, work: work.report(),
            host: v.identity.host, cores: v.processor.cores.length, processor: Math.round(v.processor.total),
            memoryKb: state.mem ? state.mem.total : 0, processes: v.processes.count, kernel: v.processes.kernel,
            top: v.processes.top.map(function (p) { return p.name; }),
            doors: v.doors.map(function (d) { return d.key; }), peers: v.peers.length,
            sessions: v.sessions.length, attention: v.attention.map(function (a) { return a.text; }),
            apps: apps.map(function (a) { return a.id; }), opened: opened,
            actions: Machine.ACTIONS.map(function (a) { return a.id; }), armed: armed, done: done,
            callouts: !processes ? [] : v.hologram.callouts.map(function (c) { return c.key; }), pointed: !processes ? "" : core.pointed, hot: hot,
            // The bezel's box; a point on its top edge at the notch, one over a wing, a wing's corner.
            bezel: onStage(46, tallY(70)).concat(onStage(1297, tallY(687))), notch: onStage(600, tallY(124)), sag: onStage(340, tallY(95.5)), corner: onStage(135, tallY(70)),
            hologram: [Math.round(core.x), Math.round(core.y), Math.round(core.width), Math.round(core.height)]
        };
    }

    // --- Type ----------------------------------------------------------------------------------
    component Txt: Text {
        textFormat: Text.PlainText
        renderType: Text.CurveRendering
        font.family: T.font; font.pixelSize: 10; font.weight: 600; font.letterSpacing: 0.7
        color: T.sky
    }
    component Num: Txt { font.family: T.mono; font.weight: 500; font.letterSpacing: 0; color: T.white }
    component Title: Item {
        id: title
        property string text
        property string figure: ""
        property color tone: T.sky
        width: 252; height: 23
        Rectangle { y: 4; width: 3; height: 12; color: title.tone }
        Txt { x: 10; y: 2; text: title.text; font.pixelSize: 12; font.weight: 700; font.letterSpacing: 1.4; color: T.frost }
        Num {
            anchors.right: parent.right; width: 120; horizontalAlignment: Text.AlignRight
            text: title.figure; font.pixelSize: text.length > 4 ? 12 : 16; y: text.length > 4 ? 2 : -1
            elide: Text.ElideRight
        }
        Rectangle { y: 21; width: parent.width; height: 0.8; color: T.a(title.tone, 0.48) }
        Rectangle { y: 21; width: 36; height: 1.4; color: title.tone }
    }
    // A straight bar with square ends, filled to a share.
    component Bar: Item {
        id: bar
        property real share: 0
        property color tone: T.sky
        height: 7
        Rectangle { anchors.fill: parent; color: T.a(bar.tone, 0.14); border.width: 0.6; border.color: T.a(bar.tone, 0.6) }
        Rectangle { x: 1.5; y: 1.5; width: Math.max(0, (bar.width - 3) * Math.min(1, bar.share)); height: bar.height - 3; color: bar.tone }
    }

    Rectangle { anchors.fill: parent; color: T.bg }

    // Honeycomb behind the glass, where it lets the pattern show: upper right and lower left.
    function comb(level) {
        var R = 46 * k, dx = 1.5 * R, dy = Math.sqrt(3) * R, d = "";
        var pools = [[width - 60 * k, headroom + 60 * k, 190 * k], [40 * k, height - 40 * k, 190 * k]];
        for (var c = -1; c * dx < width + R; c++)
            for (var r = -1; r * dy < height + dy; r++) {
                var x = c * dx, y = r * dy + (c & 1 ? dy / 2 : 0), a = 0;
                for (var p = 0; p < pools.length; p++) a = Math.max(a, Math.exp(-((x - pools[p][0]) * (x - pools[p][0]) + (y - pools[p][1]) * (y - pools[p][1])) / (2 * pools[p][2] * pools[p][2])));
                if (Math.min(2, Math.floor(a * 3.4)) !== level || a < 0.12) continue;
                for (var i = 0; i < 6; i++) d += (i ? "L" : "M") + (x + R * Math.cos(i * Math.PI / 3)).toFixed(1) + "," + (y + R * Math.sin(i * Math.PI / 3)).toFixed(1) + " ";
                d += "Z ";
            }
        return d || "M0 0";
    }
    Shape {
        visible: g.detail
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: 0.9; strokeColor: T.a(T.sky, 0.05); fillColor: "transparent"; PathSvg { path: g.comb(0) } }
        ShapePath { strokeWidth: 0.9; strokeColor: T.a(T.sky, 0.1); fillColor: "transparent"; PathSvg { path: g.comb(1) } }
        ShapePath { strokeWidth: 0.9; strokeColor: T.a(T.sky, 0.17); fillColor: T.a(T.azure, 0.03); PathSvg { path: g.comb(2) } }
    }

    // The desktop answers three questions and no more: what was open (Work.qml), what needs the
    // operator (one sentence), what to open next (one row). This machine's figures, its processes and
    // the exchange with Artemis are the machine view, a press away (`detail`).
    property string mode: "desk"
    property string chosen: "desk"
    readonly property bool detail: WorkWorld.detailed(mode)
    property var watch: null            // local.mjs watchAt
    signal openWatch()
    readonly property bool simulation: mode === "simulation"
    readonly property bool processes: mode === "processes"
    readonly property bool working: mode === "work"
    property var clients: []            // the desktop's windows, as the rail reads them
    property var toplevels: []
    property var icons: ({})
    property bool reducedMotion: false
    signal enter(string address)
    readonly property int openWindows: work.list.length
    function selectCentre(key) {
        if (key === "processes" || key === "simulation") { chosen = key; mode = key; }
        else if (key === "desk") { chosen = key; mode = WorkWorld.arrival(work.list, key); }
        else if (key === "work") { if (openWindows) mode = "work"; }
        else if (simulation && Dialogue.topics.indexOf(key) >= 0) exchange.ask(key);
    }
    onOpenWindowsChanged: {
        if (!openWindows && working) mode = chosen;
        else if (openWindows && live && mode === "desk") arrive(); // the first list, after the shell starts
    }
    // Work the operator put away stays put away; windows left on a workspace come along.
    function arrive() { mode = WorkWorld.arrival(work.list, chosen); }
    // The holograms use the screen's own pixels. Only the visible one ticks.
    Core {
        id: core
        x: g.ox + 356 * g.k; y: g.oy + g.tallY(142) * g.k
        width: 632 * g.k; height: 472 * g.f * g.k
        v: g.v
        k: g.k
        visible: g.processes
        live: visible && g.live && g.active
        still: g.still || g.reducedMotion
        opacity: g.v.ready ? 1 : 0
    }
    Exchange {
        id: exchange
        anchors.fill: core
        k: g.k; machine: g.v; reading: g.reading
        visible: g.simulation && g.v.ready
        running: visible && g.live && g.active && !g.still
    }
    Work {
        id: work
        // Without the bezel round it the ring takes the room the figures had.
        readonly property real room: g.height - g.headroom - g.footroom - 164
        // Centred in it: a tall screen leaves the same air above the ring as below.
        y: g.headroom + Math.max(0, room - 430 * k) / 2; width: g.width; height: 2 * (213 * k + 4)
        k: Math.max(0.5, Math.min(2.3, g.width / 980, room / 430)); tall: 1
        clients: g.clients; toplevels: g.toplevels; icons: g.icons; screen: [g.width, g.height]
        reducedMotion: g.reducedMotion; still: g.still
        visible: !g.detail
        standing: g.working
        running: visible && g.live && g.active
        hot: g.hot.indexOf("work:") === 0 ? g.hot.slice(5) : ""
        onEnter: address => g.enter(address)
    }
    function workStep(by) { if (working) work.step(by); }
    function workGo() { if (working) work.go(); }

    component CentreKey: Item {
        id: button
        required property string key
        required property string label
        required property bool selected
        readonly property bool lit: g.hot === "centre:" + key
        height: 25
        Component.onCompleted: g.spots["centre:" + key] = button
        GlassKey { anchors.fill: parent; selected: button.selected; hovered: button.lit }
        Txt {
            anchors.centerIn: parent; text: button.label; font.pixelSize: 10; font.letterSpacing: 1.4
            color: button.selected || button.lit ? T.white : T.mist
        }
    }

    Item {
        id: stage
        x: g.ox; y: g.oy
        width: 1344; height: 756
        visible: g.detail
        transform: Scale { xScale: g.k; yScale: g.k }

        Bezel { f: g.f }

        // The glass's small marks, with this machine's own figures.
        Txt { x: 471; y: g.tallY(123); text: g.v.processor.cores.length + " CORES"; font.pixelSize: 6; color: T.a(T.sky, 0.85) }
        Repeater {
            model: 3
            Rectangle {
                required property int index
                x: 841 + index * 7; y: g.tallY(124); width: 4; height: 4; rotation: 45
                color: index < g.v.sessions.length ? T.sky : "transparent"; border.width: 0.7; border.color: T.a(T.sky, 0.8)
            }
        }
        Txt { x: 866; y: g.tallY(123); text: String(g.v.sessions.length); font.pixelSize: 6; color: T.a(T.sky, 0.85) }
        Num { x: 412; y: g.tallY(632); text: g.v.processor.load; font.pixelSize: 6; color: T.a(T.sky, 0.85) }
        Num { x: 900; y: g.tallY(632); width: 40; horizontalAlignment: Text.AlignRight; text: String(g.state.uptime); font.pixelSize: 6; color: T.a(T.sky, 0.85) }

        Row {
            x: 672 - width / 2; y: g.tallY(124) - 33; spacing: 6
            CentreKey { key: "desk"; label: "DESKTOP"; selected: false; width: 90 }
            CentreKey { key: "simulation"; label: "AI SIMULATION"; selected: g.simulation; width: 116 }
            CentreKey { key: "processes"; label: "PROCESSES"; selected: g.processes; width: 116 }
        }
        Row {
            visible: g.simulation
            x: 672 - width / 2; y: g.tallY(606) - 26; spacing: 6
            Repeater {
                model: Dialogue.topics
                CentreKey {
                    required property string modelData
                    key: modelData; label: modelData.toUpperCase(); width: 100
                    selected: exchange.turn !== null && exchange.turn.topic === key
                }
            }
        }
        // What stands in the process hologram, said above and below it.
        Txt {
            visible: g.processes || !g.v.ready
            x: 472; y: g.tallY(150); width: 400; horizontalAlignment: Text.AlignHCenter
            text: g.v.ready ? g.v.processes.count + " PROCESSES  //  " + g.v.processes.kernel + " KERNEL THREADS" : "READING THIS MACHINE"
            font.letterSpacing: 1.6; color: T.steel.sky
        }
        Row {
            id: asks
            visible: g.processes || (g.simulation && any) || g.reading.status !== "LOCAL"
            x: 672 - width / 2; y: g.tallY(g.simulation ? 562 : 577); spacing: 6
            readonly property bool any: g.reading.status === "LOCAL" && g.v.attention.length > 0
            Rectangle { visible: asks.any; y: 2; width: 5; height: 5; rotation: 45; color: T.alert }
            Txt {
                text: g.reading.status !== "LOCAL" ? "READINGS " + g.reading.status : asks.any ? g.v.attention.map(function (a) { return a.text.toUpperCase(); }).join("  //  ") : "NO REPORTED ALERTS"
                font.pixelSize: asks.any ? 8 : 7; font.letterSpacing: 1.6
                color: asks.any ? T.alert : T.steel.azure
            }
        }
        Row {
            visible: g.processes
            x: 672 - width / 2; y: g.tallY(594); spacing: 14
            Repeater {
                model: g.v.legend
                Row {
                    id: key
                    required property var modelData
                    readonly property color tone: ({ system: T.sky, yours: T.views.browser.sky, door: T.views.page.sky, peer: T.frost })[modelData.key]
                    spacing: 5
                    Rectangle { y: 2; width: 5; height: 5; rotation: 45; color: key.tone }
                    Txt { text: key.modelData.label; color: T.mist }
                    Num { text: String(key.modelData.count); font.pixelSize: 7 }
                }
            }
        }

        // --- The left wing: what the machine is doing --------------------------------------------
        Item {
            id: left
            x: 124; y: g.tallY(80)
            width: 262; height: 596 * g.f
            transform: [
                Scale { xScale: g.narrow },
                Rotation { origin.x: 0; origin.y: left.height / 2; axis { x: 0; y: 1; z: 0 } angle: g.tilt }
            ]
            Component.onCompleted: g.spots["wing:left"] = left

            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 0.7; strokeColor: T.a(T.sky, 0.45); fillColor: T.a(T.base, 0.42)
                    PathSvg { path: "M0,16 L150,16 L138,38 L0,38 Z" }
                }
            }
            Txt { x: 9; y: 19; text: "THIS MACHINE"; font.pixelSize: 13; font.letterSpacing: 2.2; color: T.white }
            Txt { x: 1; y: 44; width: 260; elide: Text.ElideRight; font.letterSpacing: 0.4; text: g.v.identity.host + "  //  " + g.v.identity.os.toUpperCase() + "  //  KERNEL " + g.v.identity.kernel; font.pixelSize: 9; color: T.steel.sky }

            // PROCESSOR: a spoke for each core, the load on each now and over the last minutes.
            Num { x: 154; y: 23; text: g.reading.status === "LOCAL" ? g.reading.utc : g.reading.status; color: T.ice }
            Title { id: cpuTitle; x: 4; y: 66 * g.f; text: "PROCESSOR"; figure: g.reading.rows[0][1] }
            Item {
                id: radar
                x: 0; y: cpuTitle.y + 26 + (g.f - 1) * 70; width: 150; height: 150
                readonly property var now: g.v.processor.cores.length >= 3 ? g.v.processor.cores : [0, 1, 2, 3].map(function (i) { return g.v.processor.cores[i % Math.max(1, g.v.processor.cores.length)] || 0; })
                readonly property var mean: {
                    var h = g.v.processor.coreHistory, n = radar.now.length, out = [];
                    for (var c = 0; c < n; c++) {
                        var s = 0;
                        for (var i = 0; i < h.length; i++) s += h[i][c % Math.max(1, h[i].length)] || 0;
                        out.push(h.length ? s / h.length : 0);
                    }
                    return out;
                }
                readonly property real r: 58
                function at(i, share) {
                    var a = -Math.PI / 2 + 2 * Math.PI * i / now.length;
                    return (75 + r * share * Math.cos(a)).toFixed(1) + "," + (75 + r * share * Math.sin(a)).toFixed(1);
                }
                function ring(shares) {
                    var d = "";
                    for (var i = 0; i < now.length; i++) d += (i ? "L" : "M") + at(i, typeof shares === "number" ? shares : Math.max(0.04, shares[i] / 100)) + " ";
                    return d + "Z";
                }
                readonly property string spokes: {
                    var d = "";
                    for (var i = 0; i < now.length; i++) d += "M75,75 L" + at(i, 1) + " ";
                    return d;
                }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeWidth: 0.6; strokeColor: T.a(T.sky, 0.3); fillColor: "transparent"; PathSvg { path: radar.ring(1 / 3) + " " + radar.ring(2 / 3) + " " + radar.spokes } }
                    ShapePath { strokeWidth: 0.9; strokeColor: T.a(T.sky, 0.7); fillColor: T.a(T.base, 0.12); PathSvg { path: radar.ring(1) } }
                    ShapePath { strokeWidth: 0.9; strokeColor: T.a(T.azure, 0.9); fillColor: "transparent"; strokeStyle: ShapePath.DashLine; dashPattern: [3, 3]; PathSvg { path: radar.ring(radar.mean) } }
                    ShapePath { strokeWidth: 1.3; strokeColor: T.frost; fillColor: T.a(T.sky, 0.3); PathSvg { path: radar.ring(radar.now) } }
                }
            }
            Column {
                x: 145; y: radar.y + 6; spacing: 3
                Txt { text: "LOAD"; color: T.steel.sky }
                Num { text: g.v.processor.load; font.pixelSize: 10; width: 114; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
                Item { width: 1; height: 3 }
                Repeater {
                    model: Math.min(8, g.v.processor.cores.length)
                    Row {
                        required property int index
                        spacing: 5
                        Txt { width: 38; text: "CORE " + index; color: T.steel.sky; font.pixelSize: 9 }
                        Bar { y: 3; width: 37; height: 7; share: g.v.processor.cores[index] / 100 }
                        Num { width: 26; horizontalAlignment: Text.AlignRight; text: Math.round(g.v.processor.cores[index]) + "%"; font.pixelSize: 9 }
                    }
                }
            }

            // MEMORY AND STORAGE: what is held of what there is.
            Title { id: memTitle; x: 4; y: 262 * g.f; text: "MEMORY AND STORAGE"; figure: g.reading.rows[1][1]; tone: T.views.browser.sky }
            Column {
                x: 4; y: memTitle.y + 32; spacing: 7 + (g.f - 1) * 22
                Repeater {
                    model: {
                        var ok = g.reading.valid.memory;
                        var rows = [{ icon: "memory", name: "MEMORY", share: ok ? g.v.memory.pct : 0, text: ok ? g.v.memory.text : "—", tone: ok && g.v.memory.pct >= 92 ? T.alert : T.views.browser.sky }];
                        if (g.v.swap) rows.push({ icon: "memory", name: "SWAP", share: g.v.swap.pct, text: g.v.swap.text, tone: T.views.browser.azure });
                        var st = g.v.storage;
                        for (var i = 0; i < st.length && rows.length < 6; i++) {
                            var share = st[i].kind === "share";
                            rows.push({ icon: share ? "connections" : "disk", name: st[i].mount === "/" ? "DISK /" : st[i].mount.split("/").pop().toUpperCase(), share: st[i].pct,
                                        text: st[i].text, tone: !share && st[i].pct >= 90 ? T.alert : share ? T.steel.azure : T.steel.sky });
                        }
                        return rows;
                    }
                    Item {
                        id: row
                        required property var modelData
                        width: 252; height: 15
                        Icon { name: row.modelData.icon; width: 12; height: 12; y: 2; color: row.modelData.tone }
                        Txt { x: 17; y: 1; width: 60; text: row.modelData.name; elide: Text.ElideRight; color: T.mist }
                        Bar { x: 80; y: 5; width: 69; share: row.modelData.share / 100; tone: row.modelData.tone }
                        Num { x: 153; y: 1; width: 99; horizontalAlignment: Text.AlignRight; text: row.modelData.text; font.pixelSize: 10; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
                    }
                }
            }

            // NETWORK: what comes in and what goes out, over the last two minutes.
            Title { id: netTitle; x: 4; y: 432 * g.f; text: "NETWORK"; figure: g.v.network.name.toUpperCase(); tone: T.views.page.sky }
            Row {
                x: 4; y: netTitle.y + 28; spacing: 8
                Txt { text: "IN"; color: T.sky }
                Num { width: 88; text: g.reading.valid.network ? g.v.network.down : "—"; font.pixelSize: 12 }
                Txt { text: "OUT"; color: T.views.page.sky }
                Num { width: 88; text: g.reading.valid.network ? g.v.network.up : "—"; font.pixelSize: 12 }
            }
            Item {
                id: flow
                x: 4; y: netTitle.y + 50; width: 252; height: left.height - y - 36
                function trace(list) {
                    var n = Machine.HISTORY, d = "";
                    for (var i = 0; i < list.length; i++) {
                        var x = width * (n - list.length + i) / (n - 1), y = height - 2 - (height - 6) * Math.sqrt(list[i] / g.v.network.peak);
                        d += (i ? "L" : "M") + x.toFixed(1) + "," + y.toFixed(1) + " ";
                    }
                    return d || "M0 0";
                }
                readonly property string lattice: {
                    var d = "";
                    for (var i = 0; i <= 4; i++) d += "M0," + (height * i / 4).toFixed(1) + " H" + width + " ";
                    for (var j = 0; j <= 6; j++) d += "M" + (width * j / 6).toFixed(1) + ",0 V" + height + " ";
                    return d;
                }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeWidth: 0.5; strokeColor: T.a(T.sky, 0.22); fillColor: "transparent"; PathSvg { path: flow.lattice } }
                    ShapePath { strokeWidth: 1.2; strokeColor: T.views.page.sky; fillColor: "transparent"; PathSvg { path: flow.trace(g.v.network.history.up) } }
                    ShapePath { strokeWidth: 1.4; strokeColor: T.frost; fillColor: "transparent"; PathSvg { path: flow.trace(g.v.network.history.down) } }
                }
                Txt { x: 3; y: 2; text: "PEAK " + Machine.rate(g.v.network.peak).toUpperCase(); font.pixelSize: 9; color: T.steel.sky }
            }
        }

        // --- The right wing: what is at hand -----------------------------------------------------
        Item {
            id: right
            x: 1343 - 124 - 262; y: g.tallY(80)
            width: 262; height: 596 * g.f
            transform: [
                Scale { origin.x: 262; xScale: g.narrow },
                Rotation { origin.x: 262; origin.y: right.height / 2; axis { x: 0; y: 1; z: 0 } angle: -g.tilt }
            ]
            Component.onCompleted: g.spots["wing:right"] = right

            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 0.7; strokeColor: T.a(T.sky, 0.45); fillColor: T.a(T.base, 0.42)
                    PathSvg { path: "M112,16 L262,16 L262,38 L124,38 Z" }
                }
            }
            Txt { x: 124; y: 20; width: 130; horizontalAlignment: Text.AlignRight; text: g.reading.valid.uptime ? "UP " + g.v.identity.uptime : "UP —"; font.pixelSize: 11; font.letterSpacing: 1.8; color: T.white }
            Txt {
                x: 0; y: 44; width: 261; horizontalAlignment: Text.AlignRight; font.pixelSize: 9; font.letterSpacing: 0.4; elide: Text.ElideRight; color: T.steel.sky
                text: (g.v.identity.generation ? g.v.identity.generation + "  //  " : "") + "FIREWALL " + g.v.identity.firewallLabel + "  //  " + g.v.identity.user.toUpperCase()
            }

            // APPLICATIONS: what is installed, a press away.
            Title {
                id: appsTitle; x: 6; y: 66 * g.f; text: "APPLICATIONS"
                figure: "ALL  /  " + appLauncher.apps.length + "  ↗"
                tone: g.hot === "allApps" ? T.neon : T.ice
                Component.onCompleted: g.spots.allApps = appsTitle
            }
            Grid {
                x: 6; y: appsTitle.y + 30; columns: 4; columnSpacing: 4; rowSpacing: 7 + (g.f - 1) * 26
                Repeater {
                    model: g.apps
                    Item {
                        id: app
                        required property var modelData
                        readonly property bool lit: g.hot === "app:" + modelData.id
                        width: 60; height: 58
                        Component.onCompleted: g.spots["app:" + modelData.id] = app
                        Component.onDestruction: if (g.spots["app:" + modelData.id] === app) delete g.spots["app:" + modelData.id]
                        GlassKey {
                            x: 8; width: 44; height: 44; cut: 8
                            hovered: app.lit
                        }
                        Image {
                            id: art
                            x: 16; y: 8; width: 28; height: 28
                            source: app.modelData.icon ? "image://icon/" + app.modelData.icon : ""
                            sourceSize: Qt.size(96, 96)
                            visible: false
                        }
                        // In the glass's own light at rest; its true colours under the pointer.
                        MultiEffect {
                            anchors.fill: art; source: art
                            visible: art.status === Image.Ready
                            colorization: app.lit ? 0 : 0.77; colorizationColor: T.frost
                            brightness: app.lit ? 0 : 0.16
                        }
                        Icon { anchors.fill: art; visible: art.status !== Image.Ready; name: "software"; color: app.lit ? T.white : T.mist }
                        Txt { y: 45; width: 60; horizontalAlignment: Text.AlignHCenter; text: app.modelData.name.toUpperCase(); font.pixelSize: 9; font.letterSpacing: 0.3; elide: Text.ElideRight; color: app.lit ? T.white : T.mist }

                    }
                }
            }

            // ACTIONS: on the machine itself.
            Title { id: actsTitle; x: 6; y: 228 * g.f; text: "ACTIONS" }
            Column {
                id: actionRows
                x: 6; y: actsTitle.y + 32; spacing: 13 * g.f
                Grid {
                    columns: 2; columnSpacing: 6; rowSpacing: 6
                    Repeater {
                        model: Machine.ACTIONS.filter(function (a) { return !a.confirm; })
                        ActionKey { width: 123; height: 30 }
                    }
                }
                Row {
                    spacing: 6
                    Repeater {
                        model: Machine.ACTIONS.filter(function (a) { return a.confirm; })
                        ActionKey { width: 80; height: 34 }
                    }
                }
            }
            Txt { x: 6; y: actionRows.y + actionRows.height + 5; width: 252; elide: Text.ElideRight; font.pixelSize: 9; font.weight: 400; font.letterSpacing: 0.4; color: T.steel.sky; text: g.hint }

            // DOORS: what listens, and how far it can be reached from.
            Title { id: doorsTitle; x: 6; y: 396 * g.f; text: "DOORS"; figure: String(g.v.doors.length); tone: T.views.page.sky }
            Column {
                x: 6; y: doorsTitle.y + 29; spacing: 4
                Repeater {
                    model: g.v.doors.slice(0, 5)
                    Item {
                        id: door
                        required property var modelData
                        readonly property color tone: core.doorTone(modelData.scope)
                        width: 252; height: 13
                        Rectangle { x: 1; y: 4; width: 6; height: 6; rotation: 45; color: T.a(door.tone, 0.3); border.width: 0.8; border.color: door.tone }
                        Num { x: 14; text: door.modelData.port + "/" + door.modelData.proto; font.pixelSize: 9 }
                        Txt { id: doorName; x: 69; width: 48; elide: Text.ElideRight; text: door.modelData.name; color: T.mist }
                        Rectangle { x: doorName.x + doorName.implicitWidth + 6; y: 7; width: Math.max(0, 222 - reachText.implicitWidth - 6 - x); height: 0.6; color: T.a(door.tone, 0.3) }
                        Txt { id: reachText; x: 118; width: 104; elide: Text.ElideRight; font.letterSpacing: 0.4; horizontalAlignment: Text.AlignRight; text: door.modelData.reach; font.pixelSize: 9; color: door.tone }
                        Num { x: 228; width: 24; horizontalAlignment: Text.AlignRight; text: String(door.modelData.peers); font.pixelSize: 10; color: door.modelData.peers ? T.white : T.steel.azure }
                    }
                }
            }

            // SIGNED IN: at the machine, or from elsewhere.
            Title { id: whoTitle; x: 6; y: 510 * g.f; text: "SIGNED IN"; figure: String(g.v.sessions.length); tone: T.steel.sky }
            Column {
                x: 6; y: whoTitle.y + 28; spacing: 4
                Repeater {
                    model: g.v.sessions.slice(0, 3)
                    Item {
                        id: who
                        required property var modelData
                        width: 252; height: 13
                        Icon { name: "operator"; y: 1; width: 8; height: 8; color: who.modelData.remote ? T.views.page.sky : T.sky }
                        Txt { id: whoName; x: 14; width: 92; elide: Text.ElideRight; text: who.modelData.user.toUpperCase(); color: T.white }
                        Rectangle { x: whoName.x + whoName.implicitWidth + 6; y: 7; width: Math.max(0, 252 - whereText.implicitWidth - 6 - x); height: 0.6; color: T.a(T.steel.sky, 0.3) }
                        Txt { id: whereText; x: 112; width: 140; horizontalAlignment: Text.AlignRight; text: who.modelData.where; font.pixelSize: 9; elide: Text.ElideRight; color: who.modelData.remote ? T.views.page.sky : T.steel.sky }
                    }
                }
            }
        }
    }

    // What needs the operator, in one sentence; the panel under the condition holds the rest.
    Item {
        id: said
        visible: !g.detail
        readonly property var reasons: g.watch ? g.watch.reasons : []
        readonly property bool asks: g.watch !== null && g.watch.waitingOnYou > 0
        readonly property bool lit: g.hot === "attention"
        anchors.horizontalCenter: parent.horizontalCenter
        y: g.height - g.footroom - 150
        width: words.width + 24; height: 26
        Component.onCompleted: g.spots.attention = said
        Accessible.role: Accessible.Button; Accessible.name: words.text
        Accessible.onPressAction: g.openWatch()
        Rectangle { visible: said.reasons.length > 0; y: 10; width: 6; height: 6; rotation: 45; antialiasing: true; color: said.asks ? T.alert : "transparent"; border.width: 1; border.color: said.asks ? T.alert : T.sky }
        Text {
            id: words
            x: 18; anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, g.width - 120); elide: Text.ElideRight
            renderType: Text.NativeRendering; textFormat: Text.PlainText
            font.family: T.font; font.pixelSize: 15
            color: said.lit ? T.white : said.asks ? T.alert : said.reasons.length ? T.frost : T.steel.sky
            text: !g.watch ? "" : !said.reasons.length ? g.watch.line : said.reasons[0].text + (said.reasons.length > 1 ? ", and " + (said.reasons.length - 1) + " more" : "")
        }
        Rectangle { visible: said.lit; x: 18; y: 25; width: words.width; height: 1; color: T.mist }
    }

    // What to open next: the operator's applications, all of them, and this machine.
    component Tile: Item {
        id: tile
        property string key
        property string name
        property string art: ""
        property string mark: "software"
        readonly property bool lit: g.hot === key
        width: 86; height: 74
        Accessible.role: Accessible.Button; Accessible.name: name
        Accessible.onPressAction: g.press(key)
        property string held: ""
        function register() { if (held && g.spots[held] === tile) delete g.spots[held]; held = key; g.spots[key] = tile; }
        onKeyChanged: register()
        Component.onDestruction: if (g.spots[held] === tile) delete g.spots[held]
        Rectangle { anchors.fill: parent; color: T.a(T.base, tile.lit ? 0.34 : 0) }
        Rectangle { visible: tile.lit; width: parent.width; height: 2; color: T.neon }
        AppMark { anchors.horizontalCenter: parent.horizontalCenter; y: 11; size: 34; icon: tile.art; fallback: tile.mark; lit: tile.lit; tone: T.frost }
        Text {
            y: 52; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            renderType: Text.NativeRendering; textFormat: Text.PlainText
            font.family: T.font; font.pixelSize: 12; text: tile.name; color: tile.lit ? T.white : T.mist
        }
    }
    Row {
        visible: !g.detail
        anchors.horizontalCenter: parent.horizontalCenter
        y: g.height - g.footroom - 108
        spacing: 2
        Repeater {
            model: g.width < 960 ? g.apps.slice(0, 5) : g.apps
            Tile { required property var modelData; key: "desk:app:" + modelData.id; name: modelData.name; art: modelData.icon || "" }
        }
        Item { width: 21; height: 74; Rectangle { x: 10; y: 14; width: 1; height: 44; color: T.a(T.azure, 0.5) } }
        Tile { key: "allApps:desk"; name: "All apps"; mark: "software" }
        Tile { key: "centre:processes:desk"; name: "Machine"; mark: "memory" }
    }
    property string hint: "" // what the action under the pointer does
    component ActionKey: Item {
        id: act
        required property var modelData
        readonly property bool session: !!modelData.confirm
        readonly property bool armed: g.armed === modelData.id
        readonly property bool lit: g.hot === "action:" + modelData.id
        readonly property bool caution: modelData.id === "shutdown"
        readonly property color tone: armed ? T.alert : caution ? T.views.page.mist : session ? T.steel.mist : T.mist
        Component.onCompleted: g.spots["action:" + modelData.id] = act
        onLitChanged: if (lit) g.hint = modelData.about; else if (g.hint === modelData.about) g.hint = ""
        GlassKey {
            anchors.fill: parent; hovered: act.lit; quiet: act.session
            caution: act.caution; armed: act.armed
        }
        Icon {
            name: act.modelData.icon; width: act.session ? 12 : 15; height: width
            x: act.session ? (parent.width - width) / 2 : 9; y: act.session ? 4 : 7
            color: act.armed ? T.alert : act.lit ? T.white : act.tone
        }
        Txt {
            x: act.session ? 0 : 31; y: act.session ? 17 : 8; width: parent.width - x
            horizontalAlignment: act.session ? Text.AlignHCenter : Text.AlignLeft
            text: act.armed ? "PRESS AGAIN" : act.modelData.label
            font.pixelSize: act.session ? 9 : 10; font.letterSpacing: 0.9
            color: act.armed ? T.alert : act.lit ? T.white : act.session ? act.tone : T.frost
        }
    }

    // What is under the pointer in the wings. A wing is drawn in perspective and Qt's own
    // hit-testing does not follow that (it took a press on one application for another), so the
    // answer is worked out here from where each thing is drawn: the pointer is on it when it is
    // inside the four corners it is drawn between.
    property string hot: ""  // "app:<id>" or "action:<id>"
    onLiveChanged: {
        now = Date.now() / 1000;
        if (live) { seen = state; arrive(); } else hot = "";
    }
    function inside(item, x, y) {
        var c = [item.mapToItem(g, 0, 0), item.mapToItem(g, item.width, 0), item.mapToItem(g, item.width, item.height), item.mapToItem(g, 0, item.height)];
        var sign = 0;
        for (var i = 0; i < 4; i++) {
            var p = c[i], q = c[(i + 1) % 4], side = (q.x - p.x) * (y - p.y) - (q.y - p.y) * (x - p.x);
            if (side === 0) continue;
            if (sign && (side > 0) !== (sign > 0)) return false;
            sign = side;
        }
        return true;
    }
    function under(x, y) {
        if (!detail) {
            var pane = work.under(function (item) { return g.inside(item, x, y); });
            if (pane) return "work:" + pane;
        }
        for (var key in spots)
            if (key.indexOf("wing:") !== 0 && spots[key].visible && inside(spots[key], x, y)) return key;
        return "";
    }
    HoverHandler {
        cursorShape: g.hot ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPointChanged: g.hot = hovered ? g.under(point.position.x, point.position.y) : ""
        onHoveredChanged: if (!hovered) g.hot = ""
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        enabled: g.working
        property real held: 0
        onWheel: event => {
            held += event.angleDelta.y || event.angleDelta.x;
            if (Math.abs(held) >= 120) { g.workStep(held < 0 ? 1 : -1); held = 0; }
        }
    }
    TapHandler {
        onTapped: (at) => g.press(g.under(at.position.x, at.position.y))
    }
    function press(key) {
            if (key === "attention") g.openWatch();
            else if (key === "allApps:desk") g.browseApps();
            else if (key === "centre:processes:desk") g.selectCentre("processes");
            else if (key.indexOf("desk:app:") === 0) g.open(key.slice(9));
            else if (key.indexOf("work:") === 0) g.enter(key.slice(5));
            else if (key.indexOf("app:") === 0) g.open(key.slice(4));
            else if (key === "allApps") g.browseApps();
            else if (key.indexOf("action:") === 0) g.act(key.slice(7));
            else if (key.indexOf("centre:") === 0) g.selectCentre(key.slice(7));
    }
}