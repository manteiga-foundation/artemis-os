// The Glass's hologram: this machine in three dimensions (Qt Quick 3D), drawn from what
// world/machine.mjs says of it. The island is the process tree: the first process at the centre,
// each process a diamond one ring further out than the one that started it, joined to it, and
// the ground under them raised by the memory each holds. On the rim stand the doors (what
// listens), beyond them whoever is connected, joined by a beam. Over the scene, drawn in QML so
// they can be read: callouts on the busiest processes, the open doors and the peers, and the
// name of whatever the pointer rests on.
// It moves only while `live`: a slow swing and lights travelling the relations, stepped by one
// timer at `fps`. At rest nothing animates and Qt renders no frame.
import QtQuick
import QtQuick.Shapes
import QtQuick3D
import QtQuick3D.Helpers
import "Theme.js" as T
import "world/machine.mjs" as Machine

Item {
    id: core
    property var v                      // Machine.view(state)
    property bool live: true
    property bool still: false          // the swing held at its middle (sheets, checks)
    property real k: 1                  // the Glass's scale: what is drawn over the scene grows with it
    property string pointed: ""         // the key of what the pointer rests on
    property int frames: 0              // steps of motion since start (none at rest)
    property int tick: 0                // moves whenever what is drawn over the scene must follow it

    readonly property var nodes: v.processes.nodes
    readonly property var holo: v.hologram
    readonly property real island: Machine.ISLAND
    readonly property real lift: 10     // a process floats this far over its ground
    readonly property int grid: 44

    // Everything the scene is built from, made in one pass over one view, so no part of it is
    // ever a step behind another: where each thing stands by key ("pid:N", a door's "tcp/22", a
    // peer's key), the stones, the lines, and what the lights travel.
    readonly property var scene: build(v)
    readonly property var places: scene.places
    function build(v) {
        var nodes = v.processes.nodes, holo = v.hologram, places = {}, i;
        for (i = 0; i < nodes.length; i++) places["pid:" + nodes[i].pid] = [nodes[i].x, nodes[i].y + lift, nodes[i].z];
        for (i = 0; i < holo.doors.length; i++) places[holo.doors[i].key] = [holo.doors[i].x, holo.doors[i].y, holo.doors[i].z];
        for (i = 0; i < holo.peers.length; i++) places[holo.peers[i].key] = [holo.peers[i].x, holo.peers[i].y, holo.peers[i].z];
        // A process: larger the more memory it holds, brighter the more processor it takes; the
        // system's in the estate's blue, the operator's own in viridian.
        var processes = stones(nodes.map(function (n) {
            return { at: places["pid:" + n.pid], size: 3.4 + 0.42 * Math.sqrt(n.mb), rgb: T.rgb(n.kind === "yours" ? T.views.browser.sky : T.sky), gain: 0.72 + 0.5 * Math.min(1, n.cpu / 40) };
        }));
        var rim = stones(holo.doors.map(function (d) {
            return { at: places[d.key], size: 9, rgb: T.rgb(core.doorTone(d.scope)), gain: 1 };
        }).concat(holo.peers.map(function (p) {
            return { at: places[p.key], size: 7, rgb: T.rgb(T.frost), gain: 1 };
        })));
        var links = [], l = v.processes.links;
        for (i = 0; i < l.length; i++) links.push(vec(places["pid:" + l[i][0]]), vec(places["pid:" + l[i][1]]));
        // A beam: from a door to whoever came in through it, or from the shore to whoever this
        // machine reached out to; and each door's own tie to the shore.
        var beams = [], runs = [];
        for (i = 0; i < holo.beams.length; i++) {
            var b = holo.beams[i], from = b.from ? places[b.from] : shore(holo.peers[i].a), to = places[b.to];
            beams.push(vec(from), vec(to));
            runs.push(b.inbound ? [to, from] : [from, to]); // the way the connection was made
        }
        for (i = 0; i < holo.doors.length; i++) beams.push(vec(shore(holo.doors[i].a)), vec(places[holo.doors[i].key]));
        // The lights also travel from a busy process to the one that started it.
        for (i = 0; i < nodes.length && runs.length < 18; i++)
            if (nodes[i].cpu >= 2 && places["pid:" + nodes[i].parent]) runs.push([places["pid:" + nodes[i].pid], places["pid:" + nodes[i].parent]]);
        return { places: places, processes: processes, rim: rim, links: links, beams: beams, runs: runs };
    }
    readonly property var names: {
        var m = {};
        for (var i = 0; i < nodes.length; i++) {
            var n = nodes[i];
            m["pid:" + n.pid] = { title: n.name.toUpperCase(), lines: ["PID " + n.pid + " // " + n.user.toUpperCase(), Math.round(n.cpu) + "% OF A CORE // " + Math.round(n.mb) + " MB"], tone: n.kind === "yours" ? T.views.browser.sky : T.sky };
        }
        for (var d = 0; d < v.doors.length; d++) {
            var door = v.doors[d];
            m[door.key] = { title: door.port + "/" + door.proto + (door.name ? " " + door.name : ""), lines: [door.reach, door.peers ? door.peers + " CONNECTED" : "NOBODY CONNECTED"], tone: core.doorTone(door.scope) };
        }
        for (var p = 0; p < v.peers.length; p++) m[v.peers[p].key] = { title: v.peers[p].text, lines: [v.peers[p].note], tone: T.frost };
        return m;
    }
    // A door open to the network wears orpiment, the colour of what faces outward; one that
    // answers only this machine or this link, steel.
    function doorTone(scope) { return scope === "all" || scope === "address" ? T.views.page.sky : T.steel.sky; }

    // --- Geometry ------------------------------------------------------------------------------
    // A mesh's own colours are taken as linear light (a material's are not): convert, or every
    // hue comes out pale.
    function linear(c) { return Math.pow(Math.max(0, Math.min(1, c)), 2.2); }
    function tone(rgb, gain, alpha) { return Qt.vector4d(linear(rgb[0] * gain), linear(rgb[1] * gain), linear(rgb[2] * gain), alpha); }

    // The relief, rebuilt only when the island's shape changes (who runs, how much each holds).
    readonly property string shape: nodes.map(function (n) { return n.pid + ":" + Math.round(n.mb / 3); }).join(",")
    property var relief: [[], []]
    onShapeChanged: relief = buildRelief()
    function buildRelief() {
        var r = Machine.relief(nodes, grid), G = r.size, E = r.extent, h = r.heights, pos = [], col = [];
        var lo = T.rgb(T.royal), hi = T.rgb(T.frost);
        function P(i, j) { return Qt.vector3d(-E + 2 * E * i / (G - 1), h[j * G + i], -E + 2 * E * j / (G - 1)); }
        function C(y) {
            var t = Math.min(1, y / 150);
            return Qt.vector4d(core.linear(lo[0] + (hi[0] - lo[0]) * t), core.linear(lo[1] + (hi[1] - lo[1]) * t), core.linear(lo[2] + (hi[2] - lo[2]) * t), 0.3 + 0.6 * t);
        }
        for (var j = 0; j < G; j++)
            for (var i = 0; i < G; i++) {
                var y = h[j * G + i];
                if (y < 0) continue;
                if (i + 1 < G && h[j * G + i + 1] >= 0) { pos.push(P(i, j), P(i + 1, j)); col.push(C(y), C(h[j * G + i + 1])); }
                if (j + 1 < G && h[(j + 1) * G + i] >= 0) { pos.push(P(i, j), P(i, j + 1)); col.push(C(y), C(h[(j + 1) * G + i])); }
            }
        return [pos, col];
    }

    // Diamonds: an octahedron each, lighter at the top corner and deeper at the bottom, so each
    // reads as a cut stone without a light in the scene. `list`: { at, size, rgb, gain }.
    function stones(list) {
        var pos = [], idx = [], col = [];
        for (var n = 0; n < list.length; n++) {
            var o = list[n], s = o.size, x = o.at[0], y = o.at[1], z = o.at[2], b = n * 6;
            pos.push(Qt.vector3d(x, y + s * 1.35, z), Qt.vector3d(x, y - s * 1.35, z), Qt.vector3d(x + s, y, z),
                     Qt.vector3d(x - s, y, z), Qt.vector3d(x, y, z + s), Qt.vector3d(x, y, z - s));
            idx.push(b, b + 2, b + 4, b, b + 4, b + 3, b, b + 3, b + 5, b, b + 5, b + 2,
                     b + 1, b + 4, b + 2, b + 1, b + 3, b + 4, b + 1, b + 5, b + 3, b + 1, b + 2, b + 5);
            var mid = tone(o.rgb, o.gain, 1);
            col.push(tone(o.rgb, o.gain * 1.25, 1), tone(o.rgb, o.gain * 0.5, 1), mid, mid, mid, mid);
        }
        return [pos, idx, col];
    }
    function vec(a) { return Qt.vector3d(a[0], a[1], a[2]); }
    function shore(a) { return [island * Math.sin(a), 16, island * Math.cos(a)]; }
    function circle(r, y, n) {
        var out = [];
        for (var i = 0; i < n; i++) {
            var a = 2 * Math.PI * i / n, b = 2 * Math.PI * (i + 1) / n;
            out.push(Qt.vector3d(r * Math.sin(a), y, r * Math.cos(a)), Qt.vector3d(r * Math.sin(b), y, r * Math.cos(b)));
        }
        return out;
    }

    function screen(p) {
        if (!view.camera || !p) return Qt.point(-1000, -1000);
        var s = view.mapFrom3DScene(Qt.vector3d(p[0], p[1], p[2]));
        return Qt.point(s.x, s.y);
    }
    // Where something is drawn, in this item's own coordinates.
    function spot(key) {
        var p = screen(places[key]);
        return Qt.point(Math.round(p.x), Math.round(p.y));
    }
    function nearest(x, y) {
        var best = "", d = 16 * 16 * k * k;
        for (var key in places) {
            var p = screen(places[key]);
            var dd = (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y);
            if (dd < d) { d = dd; best = key; }
        }
        return best;
    }

    // The camera: 34 degrees of view, far enough to hold the island, its rim and the peers. In
    // a taller view it looks from higher up, so the island fills the room it is given.
    readonly property real pitch: Math.max(27, Math.min(42, 27 + 46 * (height / Math.max(1, width) - 0.747)))
    readonly property real tanV: Math.tan(17 * Math.PI / 180)
    readonly property real distance: Math.max(700 / (2 * tanV), 1120 / (2 * tanV * width / Math.max(1, height)))

    // --- Motion --------------------------------------------------------------------------------
    property int fps: 30
    readonly property bool moving: live && !still
    property real clock: 0       // seconds of motion so far
    property real swingClock: 0  // the swing's own: it holds still under the pointer
    readonly property real swing: 22 * Math.sin(swingClock * 2 * Math.PI / 56) // degrees, a turn and back in 56 s
    onStillChanged: if (still) swingClock = 0
    Timer {
        interval: Math.round(1000 / core.fps); repeat: true; running: core.moving
        onTriggered: {
            core.clock += interval / 1000;
            if (!hover.hovered) core.swingClock += interval / 1000;
            core.frames++;
            core.tick++;
        }
    }
    // At rest nothing ticks: follow the scene once it has settled after a change.
    Timer { id: settle; interval: 120; repeat: true; property int left: 0; running: left > 0; onTriggered: { left--; core.tick++; } }
    function follow() { settle.left = 4; }
    onWidthChanged: follow()
    onHeightChanged: follow()
    onSwingChanged: if (!moving) follow()
    onVChanged: follow()
    Component.onCompleted: { relief = buildRelief(); follow(); }

    // --- The scene -----------------------------------------------------------------------------
    View3D {
        id: view
        anchors.fill: parent
        camera: cam
        environment: ExtendedSceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent // the glass behind shows through, with no seam
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
            glowEnabled: true; glowStrength: 0.8; glowBloom: 0.3; glowIntensity: 1.0; glowHDRMinimumValue: 0.6
        }
        Node {
            y: 62
            eulerRotation.y: core.swing
            Node {
                eulerRotation.x: -core.pitch
                PerspectiveCamera { id: cam; z: core.distance; fieldOfView: 34; clipNear: 20; clipFar: 9000 }
            }
        }
        Model {
            geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: core.relief[0]; colors: core.relief[1] }
            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; vertexColorsEnabled: true; alphaMode: PrincipledMaterial.Blend }
        }
        Model {
            geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: core.scene.links }
            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.a(T.mist, 0.4); alphaMode: PrincipledMaterial.Blend }
        }
        Model {
            geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: core.scene.beams }
            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.a(T.frost, 0.7); alphaMode: PrincipledMaterial.Blend }
        }
        Model {
            geometry: ProceduralMesh { positions: core.scene.processes[0]; indexes: core.scene.processes[1]; colors: core.scene.processes[2] }
            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; vertexColorsEnabled: true; cullMode: Material.NoCulling }
        }
        Model {
            geometry: ProceduralMesh { positions: core.scene.rim[0]; indexes: core.scene.rim[1]; colors: core.scene.rim[2] }
            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; vertexColorsEnabled: true; cullMode: Material.NoCulling }
        }
        // The shore and the rim the doors stand on; two slow orbits round the whole.
        Model {
            geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: core.circle(1.06 * core.island, 0.5, 96).concat(core.circle(1.16 * core.island, 0.5, 96)) }
            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.a(T.sky, 0.38); alphaMode: PrincipledMaterial.Blend }
        }
        Node {
            eulerRotation: Qt.vector3d(14, core.clock * 2.2, 9)
            Model {
                geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: core.circle(1.36 * core.island, 40, 120) }
                materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.a(T.frost, 0.32); alphaMode: PrincipledMaterial.Blend }
            }
        }
        Node {
            eulerRotation: Qt.vector3d(-9, -core.clock * 1.4, -16)
            Model {
                geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: core.circle(1.68 * core.island, 30, 120) }
                materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.a(T.sky, 0.2); alphaMode: PrincipledMaterial.Blend }
            }
        }
        Repeater3D {
            model: 18
            Model {
                id: pulse
                required property int index
                readonly property var run: index < core.scene.runs.length ? core.scene.runs[index] : null
                readonly property real span: 1.6 + (index * 409 % 1900) / 1000
                readonly property real t: ((core.clock + index * 0.37) / span) % 1
                source: "#Sphere"
                scale: Qt.vector3d(0.05, 0.05, 0.05)
                visible: core.moving && run !== null
                position: run ? Qt.vector3d(run[0][0] + (run[1][0] - run[0][0]) * t, run[0][1] + (run[1][1] - run[0][1]) * t, run[0][2] + (run[1][2] - run[0][2]) * t) : Qt.vector3d(0, 0, 0)
                materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.neon }
            }
        }
    }

    // --- Over the scene ------------------------------------------------------------------------
    component Cap: Text {
        textFormat: Text.PlainText
        renderType: Text.CurveRendering
        font.family: T.font; font.pixelSize: Math.round(7.5 * core.k); font.weight: 600; font.letterSpacing: 1.3 * core.k
        color: T.sky
    }
    component Diamond: Item {
        id: dm
        property color tone: T.sky
        property real size: 14 * core.k
        width: size; height: size
        Rectangle {
            anchors.centerIn: parent
            width: dm.size * 0.72; height: width; rotation: 45
            color: T.a(dm.tone, 0.16); border.color: dm.tone; border.width: Math.max(1, 1.2 * core.k)
            antialiasing: true
        }
    }

    // Where each callout's words go: beside its mark, on the outer side, none over another.
    readonly property var boxes: {
        core.tick;
        var out = {}, placed = [], list = holo.callouts, i;
        // The marks themselves are in the way of words too.
        for (i = 0; i < list.length; i++) {
            var m = screen(places[list[i].key]);
            placed.push({ x: m.x - 9 * k, y: m.y - 9 * k, w: 18 * k, h: 18 * k });
        }
        for (i = 0; i < list.length; i++) {
            var p = screen(places[list[i].key]);
            var w = 124 * k, h = (15 + 10 * list[i].lines.length) * k, right = p.x >= width / 2;
            var x = Math.max(4, Math.min(width - w - 4, right ? p.x + 34 * k : p.x - 34 * k - w));
            // A door's words stand above it, a peer's below: they share a line of sight.
            var y = Math.max(4, Math.min(height - h - 4, p.y + (list[i].kind === "peer" ? 16 : list[i].kind === "door" ? -62 : -34) * k));
            for (var pass = 0; pass < 8; pass++) {
                var hit = false;
                for (var q = 0; q < placed.length; q++) {
                    var b = placed[q];
                    if (x < b.x + b.w + 6 && b.x < x + w + 6 && y < b.y + b.h + 5 && b.y < y + h + 5) { y = b.y + b.h + 6; hit = true; }
                }
                if (!hit) break;
            }
            y = Math.min(height - h - 4, y);
            placed.push({ x: x, y: y, w: w, h: h });
            out[list[i].key] = { px: p.x, py: p.y, x: x, y: y, w: w, h: h, right: right };
        }
        return out;
    }
    Repeater {
        model: core.holo.callouts
        Item {
            id: call
            required property var modelData
            readonly property var box: core.boxes[modelData.key] || { px: -100, py: -100, x: -400, y: -400, w: 10, h: 10, right: true }
            readonly property color tone: core.names[modelData.key] ? core.names[modelData.key].tone : T.sky
            anchors.fill: parent
            Diamond { x: call.box.px - width / 2; y: call.box.py - height / 2; tone: call.tone }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: Math.max(1, core.k); strokeColor: T.a(call.tone, 0.85); fillColor: "transparent"
                    startX: call.box.px + (call.box.right ? 7 : -7) * core.k; startY: call.box.py - 5 * core.k
                    PathLine { x: call.box.right ? call.box.x : call.box.x + call.box.w; y: call.box.y + 13 * core.k }
                    PathLine { x: call.box.right ? call.box.x + call.box.w : call.box.x; y: call.box.y + 13 * core.k }
                }
            }
            Rectangle { x: call.box.x - 3; y: call.box.y - 2; width: call.box.w + 6; height: call.box.h + 4; color: T.a(T.bg, 0.62) }
            Cap {
                x: call.box.x; y: call.box.y; width: call.box.w
                horizontalAlignment: call.box.right ? Text.AlignLeft : Text.AlignRight
                text: call.modelData.title; color: T.white; font.pixelSize: Math.round(8.5 * core.k); elide: Text.ElideRight
            }
            Column {
                x: call.box.x; y: call.box.y + 16 * core.k; width: call.box.w; spacing: 1
                Repeater {
                    model: call.modelData.lines
                    Cap {
                        required property string modelData
                        width: parent.width; horizontalAlignment: call.box.right ? Text.AlignLeft : Text.AlignRight
                        text: modelData; color: call.tone; font.pixelSize: Math.round(6.5 * core.k); font.letterSpacing: core.k; elide: Text.ElideRight
                    }
                }
            }
        }
    }

    // What the pointer rests on: named, with what is known of it. The island holds still meanwhile.
    HoverHandler {
        id: hover
        onPointChanged: core.pointed = hovered ? core.nearest(point.position.x, point.position.y) : ""
        onHoveredChanged: if (!hovered) core.pointed = ""
    }
    Item {
        id: tip
        readonly property var what: core.pointed ? core.names[core.pointed] : null
        readonly property point at: { core.tick; return core.pointed ? core.screen(core.places[core.pointed]) : Qt.point(0, 0); }
        visible: what !== null && what !== undefined
        x: Math.max(4, Math.min(core.width - width - 4, at.x + 14 * core.k))
        y: Math.max(4, at.y - height - 12 * core.k)
        width: words.width + 20 * core.k; height: words.height + 14 * core.k
        Chamfer { anchors.fill: parent; cut: 7; fill: T.a(T.deep, 0.96); border: tip.what ? tip.what.tone : T.sky }
        Column {
            id: words
            x: 10 * core.k; y: 7 * core.k; spacing: 2
            Cap { text: tip.what ? tip.what.title : ""; color: T.white; font.pixelSize: Math.round(9 * core.k) }
            Repeater {
                model: tip.what ? tip.what.lines : []
                Cap { required property string modelData; text: modelData; color: T.mist; font.pixelSize: Math.round(7 * core.k) }
            }
        }
    }
    Diamond { visible: tip.visible; x: tip.at.x - width / 2; y: tip.at.y - height / 2; size: 20 * core.k; tone: T.white }
}
