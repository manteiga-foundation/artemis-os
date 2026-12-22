// The conversation on the Glass. A turn holds one machine reading; the moving
// light and the words are two views of the same simulated event, never a model log.
import QtQuick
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

    Heart {
        anchors.fill: parent
        clock: exchange.clock; zoom: exchange.zoom; radiusScale: exchange.radiusScale
        wireAlpha: exchange.wireAlpha; ink: exchange.ink; mint: exchange.mint
        stirred: exchange.phase === 4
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