// The conversation on the Glass. A turn holds one machine reading; the moving
// light and the words are two views of the same simulated event, never a model log.
import QtQuick
import QtQuick.Shapes
import QtQuick3D
import QtQuick3D.Helpers
import "Theme.js" as T
import "world/dialogue.mjs" as Dialogue

Item {
    id: exchange
    required property var machine
    required property var reading
    property string requested: "memory"
    required property real k
    required property bool running
    property int frames: 0
    property real elapsed: 0
    property real clock: 0
    property var turn: null
    readonly property var event: turn ? Dialogue.frame(turn, elapsed) : null
    readonly property int phase: event ? event.index : -1
    readonly property color mint: T.views.browser.mist
    readonly property color ink: phase === 2 || phase === 3 ? mint : phase === 0 ? T.frost : T.player
    // Keep the mesh clear of the reply even on the shortest supported stage.
    readonly property real radiusScale: Math.max(0, Math.min(1.11, (height / 2 - 114 * k) / Math.max(1, 115 * zoom)))
    readonly property real zoom: k * Math.sqrt(height / Math.max(1, 472 * k))
    // A mesh line is one device pixel. On compact screens the strands are
    // closer together, so let more of the background show between crossings.
    readonly property real wireAlpha: Math.min(0.85, 0.39 + 0.18 * zoom)
    function ask(topic) {
        requested = topic;
        elapsed = 0;
        turn = visible && reading && machine ? Dialogue.begin(topic, machine, reading) : null;
    }
    function report() {
        return turn ? { topic: turn.topic, utc: turn.utc, question: question.text, route: event.route,
                        result: turn.result, answer: event.answer, detail: detail.text } : {};
    }
    function refresh() {
        if (!visible || !reading || reading.status !== "LOCAL") turn = null;
        else if (!turn) ask(requested);
    }
    // The view and freshness are bindings on the same snapshot. Read both after propagation.
    onReadingChanged: Qt.callLater(refresh)
    onVisibleChanged: Qt.callLater(refresh)
    Component.onCompleted: refresh()
    Timer {
        id: tick
        interval: 33; repeat: true; running: exchange.running && exchange.turn !== null
        property real last: 0
        onRunningChanged: last = Date.now()
        onTriggered: {
            var now = Date.now(), dt = Math.max(0, Math.min(250, now - last));
            last = now;
            exchange.frames++;
            exchange.clock += dt / 1000;
            if (exchange.elapsed + dt >= Dialogue.duration) {
                var i = Dialogue.topics.indexOf(exchange.turn.topic);
                exchange.ask(Dialogue.topics[(i + 1) % Dialogue.topics.length]);
            } else exchange.elapsed += dt;
        }
    }

    // Build each filament once. Two counter-rotating shells fold around the
    // same axis; only their transforms and the light in transit change per tick.
    function threads(radius, count, twist) {
        var lines = [], stars = [];
        for (var j = 0; j < count; j++) {
            var a = 2 * Math.PI * j / count, prev;
            for (var i = 0; i <= 80; i++) {
                var u = Math.PI * i / 80;
                var t = a + twist * Math.cos(u) + 0.22 * Math.sin(4 * u + a * 3);
                var r = radius * (1 + 0.11 * Math.sin(5 * a + 6 * u) * Math.sin(u));
                var p = Qt.vector3d(r * Math.sin(u) * Math.cos(t), r * Math.cos(u), r * Math.sin(u) * Math.sin(t));
                if (i) lines.push(prev, p);
                if ((i + 17 * j) % 23 === 0 && i > 5 && i < 75) {
                    stars.push(p.minus(Qt.vector3d(1.6, 0, 0)), p.plus(Qt.vector3d(1.6, 0, 0)),
                               p.minus(Qt.vector3d(0, 1.6, 0)), p.plus(Qt.vector3d(0, 1.6, 0)));
                }
                prev = p;
            }
        }
        return [lines, stars];
    }
    function orbit(r, length = 180) {
        var out = [];
        for (var i = 0; i < length; i++) {
            var a = Math.PI * i / 90, b = Math.PI * (i + 1) / 90;
            out.push(Qt.vector3d(r * Math.cos(a), 0, r * Math.sin(a)), Qt.vector3d(r * Math.cos(b), 0, r * Math.sin(b)));
        }
        return out;
    }
    readonly property var outer: threads(104, 108, 1.9)
    readonly property var inner: threads(70, 64, -2.6)
    component Filament: Model {
        id: wire
        required property var points
        required property color ink
        geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: wire.points }
        materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: wire.ink; alphaMode: PrincipledMaterial.Blend }
    }
    Shape {
        anchors.centerIn: parent
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 195; centerY: 195; focalX: 195; focalY: 195; centerRadius: 195
                GradientStop { position: 0; color: T.a(T.arc, 0.72) }
                GradientStop { position: 0.18; color: T.a(T.ice, 0.32) }
                GradientStop { position: 0.56; color: T.a(T.ice, 0.10) }
                GradientStop { position: 1; color: "transparent" }
            }
            PathSvg { path: "M0,0 H390 V390 H0 Z" }
        }
        width: 390; height: 390; scale: 1.2 * exchange.zoom
    }
    View3D {
        anchors.fill: parent
        camera: cam
        environment: ExtendedSceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent
            antialiasingMode: SceneEnvironment.MSAA; antialiasingQuality: SceneEnvironment.High
            glowEnabled: true; glowStrength: 0.95; glowBloom: 0.34; glowIntensity: 1.1; glowHDRMinimumValue: 0.44
        }
        OrthographicCamera { id: cam; z: 600; clipNear: 10; clipFar: 1200 }
        Node {
            readonly property real magnification: exchange.zoom * exchange.radiusScale
            scale: Qt.vector3d(magnification, magnification, magnification)
            Node {
                eulerRotation: Qt.vector3d(-24 + 12 * Math.sin(exchange.clock * 0.42), exchange.clock * 15, 27)
                Filament { points: exchange.outer[0]; ink: T.a(T.ice, 0.58 * exchange.wireAlpha) }
                Filament { points: exchange.outer[1]; ink: T.neon }
            }
            Node {
                eulerRotation: Qt.vector3d(40, -exchange.clock * 24, -32)
                readonly property real breath: 1 + (exchange.phase === 4 ? 0.13 : 0.055) * Math.sin(exchange.clock * 4)
                scale: Qt.vector3d(breath, breath, breath)
                Filament { points: exchange.inner[0]; ink: T.a(exchange.ink, 0.73 * exchange.wireAlpha) }
                Filament { points: exchange.inner[1]; ink: T.neon }
            }
            Repeater3D {
                model: 2
                Node {
                    id: ring
                    required property int index
                    eulerRotation: Qt.vector3d(18 + index * 7, 0, index ? -26 : 22)
                    readonly property real radius: index ? 156 : 169
                    Filament { points: exchange.orbit(ring.radius); ink: T.a(ring.index ? exchange.mint : T.arc, 0.78) }
                    Node {
                        eulerRotation.y: exchange.clock * (ring.index ? -50 : 39)
                        Filament {
                            points: exchange.orbit(ring.radius, 21)
                            eulerRotation.y: ring.index ? 42 : 0
                            ink: T.neon
                        }
                        Model {
                            x: ring.radius; source: "#Sphere"; scale: Qt.vector3d(0.045, 0.045, 0.045)
                            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.neon }
                        }
                    }
                }
            }
        }
    }

    // The white point shines through the crossing strands rather than being
    // occluded by them. This is a small static gradient, not a full-scene blur.
    Shape {
        anchors.centerIn: parent; width: 100; height: 100; scale: exchange.zoom
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 50; centerY: 50; focalX: 50; focalY: 50; centerRadius: 50
                GradientStop { position: 0; color: T.neon }
                GradientStop { position: 0.075; color: T.neon }
                GradientStop { position: 0.15; color: T.a(T.arc, 0.83) }
                GradientStop { position: 0.48; color: T.a(T.arc, 0.32) }
                GradientStop { position: 1; color: "transparent" }
            }
            PathSvg { path: "M0 0 H100 V100 H0 Z" }
        }
    }
    component Caption: Text {
        renderType: Text.CurveRendering; textFormat: Text.PlainText
        font.family: T.font; font.pixelSize: Math.round(11 * exchange.k); font.weight: 600
        font.letterSpacing: 1.6 * exchange.k; color: T.mist
        horizontalAlignment: Text.AlignHCenter
    }
    // The four terminals stay put. A packet crosses the active path toward
    // Artemis for input and results, away from her for a tool call or a reply.
    Repeater {
        model: ["YOU", "CONTEXT", "TOOL", "REPLY"]
        Item {
            id: port
            required property int index
            required property string modelData
            readonly property bool east: index >= 2
            readonly property bool lower: index === 1 || index === 3
            readonly property bool active: [0, 1, 2, 2, 3, 3][exchange.phase] === index
            readonly property color tone: index === 2 ? exchange.mint : index === 0 ? T.frost : T.player
            readonly property real travel: exchange.event ? exchange.event.progress : 0
            readonly property real positionOnLine: exchange.phase === 2 || exchange.phase === 4 ? travel : 1 - travel
            x: exchange.width / 2 + (east ? 196 : -196) * exchange.k
            y: exchange.height / 2 + (lower ? 67 : -67) * exchange.zoom
            Item {
                transformOrigin: Item.TopLeft
                rotation: Math.atan2(exchange.height / 2 - port.y, exchange.width / 2 - port.x) * 180 / Math.PI
                width: Math.max(0, Math.hypot(exchange.width / 2 - port.x, exchange.height / 2 - port.y) - 98 * exchange.zoom * exchange.radiusScale)
                Rectangle { width: parent.width; height: exchange.k; color: T.a(port.tone, port.active ? 0.85 : 0.27) }
                Glow {
                    visible: port.active && exchange.phase !== 5
                    x: (1 - port.positionOnLine) * parent.width - width / 2; y: -height / 2
                    width: 6 * exchange.k; height: width; glow: port.tone
                    Rectangle { anchors.fill: parent; rotation: 45; color: T.neon }
                }
            }
            Glow {
                visible: port.active; width: 13 * exchange.k; height: width; x: -width / 2; y: x
                glow: T.a(port.tone, 0.66); blurMax: 16; pad: 12
                Rectangle { anchors.fill: parent; rotation: 45; color: T.a(port.tone, 0.34) }
            }
            Rectangle {
                width: (port.active ? 11 : 7) * exchange.k; height: width; x: -width / 2; y: x; rotation: 45
                border.color: port.tone; border.width: 1; color: port.active ? port.tone : T.bg2
            }
            Caption {
                anchors.verticalCenter: parent.verticalCenter
                x: port.east ? 14 * exchange.k : -width - 14 * exchange.k
                text: port.modelData; color: port.active ? T.neon : port.tone
                font.weight: port.active ? 700 : 600
            }
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 9 * exchange.k; spacing: 3 * exchange.k
        Caption { anchors.horizontalCenter: parent.horizontalCenter; text: exchange.turn ? "YOU  //  " + exchange.turn.tool.toUpperCase() + "  //  " + exchange.turn.utc : "WAITING FOR LOCAL DATA"; color: T.player }
        Caption {
            id: question
            anchors.horizontalCenter: parent.horizontalCenter; text: exchange.turn ? exchange.turn.question : ""
            font.pixelSize: Math.round(17 * exchange.k); font.letterSpacing: 0.25 * exchange.k; color: T.white
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - 112 * exchange.k; spacing: 3 * exchange.k
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 8 * exchange.k
            Mark { size: 15 * exchange.k; ink: exchange.ink }
            Caption { text: exchange.event ? "ARTEMIS  //  " + exchange.event.label.toUpperCase() : ""; color: exchange.ink }
        }
        Caption {
            id: detail
            anchors.horizontalCenter: parent.horizontalCenter; text: exchange.event ? exchange.event.detail : ""
            font.pixelSize: Math.round(15 * exchange.k); font.letterSpacing: 0.25 * exchange.k; color: T.white
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 4 * exchange.k
            Repeater {
                model: 6
                Rectangle {
                    required property int index
                    width: 31 * exchange.k; height: 2 * exchange.k; color: T.a(T.sky, 0.22)
                    Rectangle {
                        height: parent.height; color: index === exchange.phase ? T.neon : T.player
                        width: parent.width * (index < exchange.phase || exchange.phase === 5 ? 1 : index === exchange.phase ? exchange.event.progress : 0)
                    }
                }
            }
        }
    }
}