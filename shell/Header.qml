// The header: the instrument strip (docs/plan.md, Part 1). Left to right: Start, the condition, the
// readouts, the pulse, Artemis, the watch, the system cluster, the clock.
// It draws what `world` holds and decides nothing itself: this machine on watch (world/local.mjs), or
// the sample shift while it is rehearsed (world/header.mjs), which wears SIM.
// Gold is kept for what needs the operator: a detection, Artemis waiting, the alert level.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "Theme.js" as T
import "world/machine.mjs" as Machine

Item {
    id: h
    property bool active: false
    property bool reducedMotion: false
    property var world
    property bool startOpen: false
    signal toggleStart()
    signal toggleWatch()
    signal toggleNotices()
    property bool watchOpen: false
    property int unread: 0              // notices not looked at yet
    property bool quiet: false
    readonly property bool local: world.kind === "local"
    signal openTool(string tool)

    // The same moment in the machine's own zone: the clock turns to it under the pointer.
    property var localClock: world.clock
    property string zoneName: "UTC"
    readonly property bool clockHere: clock.here
    readonly property string clockText: clock.here ? localStamp.text : utcStamp.text

    height: 44
    property int inset: 14               // from here to the screen's own edge, on either side
    readonly property real conditionX: { compact; width; return condition.x; }

    // The condition ladder, lowest to highest (world/header.mjs LEVELS): what is being done.
    readonly property var ladder: ["CALM", "WATCH", "ALERT", "ENGAGED", "CONTAINING"]
    readonly property string conditionWord: level < 0 ? "NO READING" : ladder[level]
    // The readouts: key, caption, and the caption when the strip is narrow.
    // On this machine the strip stays short: Start, the condition, the controls, the clock. Its figures
    // are one press away, each beside its reason (WatchPanel.qml). A rehearsal carries the estate's.
    readonly property var none: []
    readonly property var sampleReadouts: [
        ["cases", "CASES", "CASES"], ["detections", "DETECTIONS", "DETECT"],
        ["exposure", "EXPOSURE", "EXPOSED"], ["coverage", "COVERAGE", "COVER"]
    ]
    readonly property var readouts: local ? none : sampleReadouts
    function figure(k) {
        var w = h.world;
        if (!w.coverage) return "";
        switch (k) {
        case "cases": return String(w.cases);
        case "detections": return String(w.detections24h);
        case "exposure": return String(w.exposure);
        case "coverage": return w.coverage.reporting + "/" + w.coverage.total;
        }
        return "";
    }
    // What rose within the hour, beside the figure.
    function rise(k) {
        return k === "detections" && h.world.detections1h > 0 ? "+" + h.world.detections1h : "";
    }
    readonly property var stateWords: ({ watching: "WATCHING", hunting: "HUNTING", thinking: "THINKING", acting: "ACTING", waiting: "WAITING ON YOU", standby: "STANDBY" })
    // Only SYS leaves the sample shift. Never substitute the scenario on a gap.
    property var reading: Machine.watch(Machine.empty(), 0, false)
    readonly property var sysRows: reading.rows
    // The pointer is on the machine's cell: the shell hangs the figures under it, `sysGap` from
    // the header's right edge.
    readonly property bool sysOpen: sys.open
    property real sysGap: 0

    // The condition's colour, and the header's own lines leaning toward it as the level rises.
    readonly property int level: world.level
    property color tone: level < 0 ? T.steel.sky : T.levels[level]
    property color line: level < 0 ? T.steel.azure : T.mix(T.azure, T.levels[level], T.lean[level])
    Behavior on tone { ColorAnimation { duration: 500 } }
    Behavior on line { ColorAnimation { duration: 900 } }
    function al(c, alpha) { return Qt.rgba(c.r, c.g, c.b, alpha); }

    // Giving way when the strip is too narrow, in this order: 1 the pulse loses its caption, 2 readout
    // captions shorten, 3 the Start button loses its badge, 4 the pulse goes, 5 the watch goes and the
    // cells close up, 6 SYS goes, 7 the clock keeps only the time, 8 the last two readouts go. What is measured here stays longest.
    // Measured against the widest state of the cells that change with the world. It is measured again
    // when the strip carries something else (`shape`), never for a figure, so it does not flicker.
    property int compact: 0
    readonly property real avail: width
    function need() { return h.local ? row.implicitWidth + 28 : row.implicitWidth - artemis.implicitWidth + artemis.maxW + 28; }
    function fit() { compact = 0; fitter.restart(); }
    Timer {
        id: fitter
        interval: 30; repeat: true
        onTriggered: if (h.need() > h.avail && h.compact < 8) h.compact++; else stop()
    }
    onWidthChanged: fit()
    Component.onCompleted: fit()
    readonly property string shape: local + " " + (level < 0) + " " + (unread > 0)
    onShapeChanged: settle.restart()
    Timer { id: settle; interval: 450; onTriggered: h.fit() } // the new cells have their widths by now

    // Where each zone is, for the checks in tests/: { name: [x, width] } in header pixels.
    function zones() {
        var out = { compact: compact, badge: start.badge, need: Math.round(need()), avail: Math.round(avail) };
        var items = { start: start, condition: condition, readouts: readoutRow, pulse: pulse, artemis: artemis, watch: watch, system: system, clock: clock };
        for (var k in items) {
            var it = items[k];
            out[k] = it.visible && it.width > 0 ? [Math.round(it.mapToItem(h, 0, 0).x), Math.round(it.width)] : null;
        }
        return JSON.stringify(out);
    }

    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300 } }

    // The ground runs to the edges of the screen; what stands on it keeps the shell's margin.
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -h.inset; anchors.rightMargin: -h.inset
        gradient: Gradient {
            GradientStop { position: 0; color: T.a(T.bg2, 0.98) }
            GradientStop { position: 1; color: T.a(T.bg2, 0.94) }
        }
    }

    // One rule under the strip, drawn in from both ends; it takes the condition's colour.
    Item {
        id: frame
        anchors.fill: parent
        property real draw: 0
        readonly property color ink: h.al(h.line, h.level < 2 ? 0.4 : 0.8)
        Rectangle { x: -h.inset; y: h.height - 1; width: frame.draw * (h.width / 2 + h.inset); height: 1; color: frame.ink }
        Rectangle { x: h.width + h.inset - width; y: h.height - 1; width: frame.draw * (h.width / 2 + h.inset); height: 1; color: frame.ink }
        states: State { when: h.active; PropertyChanges { target: frame; draw: 1 } }
        transitions: [
            Transition { to: "*"; NumberAnimation { property: "draw"; duration: h.active ? T.enterMs : T.exitMs; easing.type: Easing.OutSine } }
        ]
    }

    // A caption and its figure.
    component Stat: Reveal {
        id: s
        property string label
        property string value
        property string plus: ""
        property real minValue: 18
        dy: -6
        implicitWidth: srow.implicitWidth
        implicitHeight: 21
        Row {
            id: srow
            spacing: 8
            Decipher {
                value: s.label
                active: s.active
                delay: s.delay
                anchors.baseline: val.baseline
                font.family: T.font; font.pixelSize: 13; font.weight: 600; font.letterSpacing: 1.6
                color: T.azure
            }
            Text {
                textFormat: Text.PlainText
                id: val
                text: s.value
                renderType: Text.NativeRendering
                width: Math.max(implicitWidth, s.minValue)
                font.family: T.mono; font.pixelSize: 15; font.weight: 500
                color: T.white
            }
            Text {
                textFormat: Text.PlainText
                visible: s.plus !== ""
                text: s.plus
                renderType: Text.NativeRendering
                anchors.baseline: val.baseline
                font.family: T.mono; font.pixelSize: 13; font.weight: 500
                color: T.alert
            }
        }
    }

    // The clock's stamp: day // time ZONE. Two of them trade places, swiftly, as the pointer
    // comes to the clock and goes.
    component Stamp: Row {
        id: st
        property var time
        property string zone
        property bool shown: true
        property int from: 1 // where it waits while not shown: below (1) or above (-1)
        property bool dim: false
        readonly property string text: (h.compact < 7 ? time.day + " // " : "") + time.hh + ":" + time.mm + " " + zone
        anchors.right: parent.right
        y: shown ? 0 : from * 8
        opacity: shown ? 1 : 0
        height: 22
        spacing: 9
        Behavior on y { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 130 } }
        Text {
            textFormat: Text.PlainText
            visible: h.compact < 7
            text: st.time.day
            renderType: Text.NativeRendering
            anchors.verticalCenter: parent.verticalCenter
            font.family: T.mono; font.pixelSize: 14; font.weight: 500; font.letterSpacing: 1.04
            color: T.mist
        }
        Text {
            textFormat: Text.PlainText
            visible: h.compact < 7
            text: "//"
            renderType: Text.NativeRendering
            anchors.verticalCenter: parent.verticalCenter
            font.family: T.mono; font.pixelSize: 14; font.weight: 500
            color: T.azure
        }
        Glow {
            width: digits.implicitWidth; height: 22
            anchors.verticalCenter: parent.verticalCenter
            glow: T.a(T.azure, 0.7); blur: 1.0; blurMax: 20; pad: 14
            Row {
                id: digits
                Text { textFormat: Text.PlainText; id: hh; text: st.time.hh; renderType: Text.NativeRendering; font.family: T.mono; font.pixelSize: 16; font.weight: 500; font.letterSpacing: 1.04; color: T.white }
                Text { text: ":"; opacity: st.dim ? 0.15 : 1; renderType: Text.NativeRendering; font: hh.font; color: T.white }
                Text { textFormat: Text.PlainText; text: st.time.mm; renderType: Text.NativeRendering; font: hh.font; color: T.white }
            }
        }
        Text {
            textFormat: Text.PlainText
            text: st.zone
            renderType: Text.NativeRendering
            anchors.verticalCenter: parent.verticalCenter
            font.family: T.mono; font.pixelSize: 13; font.weight: 500; font.letterSpacing: 1.4
            color: T.azure
        }
    }

    // A small square button holding an icon.
    component IconButton: Item {
        id: ib
        property string icon
        required property string tool
        required property string label
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: h.openTool(tool)
        width: 29; height: 29
        Chamfer { visible: im.containsMouse; anchors.fill: parent; fill: T.a(T.royal, 0.4); border: T.a(T.azure, 0.5) }
        Icon { name: ib.icon; width: 17; height: 17; anchors.centerIn: parent; color: im.containsMouse ? T.white : T.sky }
        MouseArea {
            id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: h.openTool(ib.tool)
        }
    }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: h.compact >= 5 ? 14 : 18

        // A. Start: the brand is the button.
        Item {
            id: start
            readonly property bool lit: sm.containsMouse || h.startOpen
            readonly property bool badge: h.compact < 3
            implicitHeight: 31
            implicitWidth: brand.implicitWidth + 28
            Layout.alignment: Qt.AlignVCenter
            Chamfer {
                anchors.fill: parent
                cut: 8
                fill: h.startOpen ? T.a(T.base, 0.75) : start.lit ? T.a(T.royal, 0.5) : T.a(T.base, 0.28)
                border: start.lit ? T.a(T.mist, 0.95) : T.a(T.azure, 0.8)
            }
            Row {
                id: brand
                spacing: 12
                anchors.centerIn: parent
                Mark { size: 21; anchors.verticalCenter: parent.verticalCenter; ink: start.lit ? T.white : T.sky }
                Decipher {
                    value: "ARTEMIS"
                    active: h.active
                    delay: 1 * T.staggerMs
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: T.font; font.pixelSize: 15; font.weight: 700; font.letterSpacing: 4.32
                    color: T.white
                }
                Rectangle { visible: start.badge; width: 1; height: 16; color: T.a(T.azure, 0.7); anchors.verticalCenter: parent.verticalCenter }
                Decipher {
                    visible: start.badge
                    value: "CYBER DEFENSE"
                    active: h.active
                    delay: 2 * T.staggerMs
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: T.mono; font.pixelSize: 13; font.weight: 600; font.letterSpacing: 2.6
                    color: start.lit ? T.white : T.mist
                }
            }
            MouseArea {
                id: sm
                anchors.fill: parent
                // The corner of the screen is part of the button: thrown there, the pointer is on it.
                anchors.leftMargin: -14 - h.inset; anchors.topMargin: -8; anchors.bottomMargin: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: h.toggleStart()
            }
        }

        // B. The condition: a word, a colour and a place on the ladder. A press opens its reasons.
        Item {
            id: condition
            Accessible.role: Accessible.Button
            Accessible.name: "Condition: " + h.conditionWord + ". Show the reasons"
            Accessible.onPressAction: h.toggleWatch()
            Rectangle { x: -8; width: parent.width + 16; height: 34; y: -4; color: T.a(T.base, h.watchOpen ? 0.5 : why.containsMouse ? 0.32 : 0) }
            Rectangle { x: -8; y: 29; width: parent.width + 16; height: 1; color: T.mist; visible: h.watchOpen || why.containsMouse }
            implicitHeight: 26
            implicitWidth: place.implicitWidth
            Layout.alignment: Qt.AlignVCenter
            // The widest word of the ladder holds the width, so nothing beside it moves.
            Column {
                id: widest
                opacity: 0
                Repeater {
                    model: h.ladder
                    Text { textFormat: Text.PlainText; text: modelData; font: word.font }
                }
            }
            Row {
                id: place
                spacing: h.compact >= 3 ? 5 : 9
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    visible: !h.local
                    text: "SIM"; color: T.steel.sky; anchors.verticalCenter: parent.verticalCenter
                    font.family: T.mono; font.pixelSize: 13; font.letterSpacing: 1
                }
                // Five pips, lit up to the level.
                Row {
                    spacing: 3
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: 5
                        Rectangle {
                            width: 6; height: 12
                            color: index <= h.level ? h.tone : "transparent"
                            border.width: 1
                            border.color: index <= h.level ? h.tone : T.a(T.azure, 0.55)
                        }
                    }
                }
                Glow {
                    width: widest.implicitWidth; height: 22
                    anchors.verticalCenter: parent.verticalCenter
                    glow: h.al(h.tone, 0.55); blur: 0.7; blurMax: 14; pad: 12
                    Decipher {
                        id: word
                        value: h.conditionWord
                        active: h.active
                        delay: 3 * T.staggerMs
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: T.font; font.pixelSize: 16; font.weight: 700; font.letterSpacing: 2.6
                        color: h.tone
                    }
                }
            }
            MouseArea { id: why; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: h.toggleWatch() }
        }

        Rectangle { visible: !h.local; implicitWidth: 1; implicitHeight: 18; color: T.a(T.azure, 0.4); Layout.alignment: Qt.AlignVCenter }

        // C. The readouts: each will open the view that explains it.
        Row {
            id: readoutRow
            visible: !h.local
            spacing: 21
            Layout.alignment: Qt.AlignVCenter
            Repeater {
                model: h.readouts
                Stat {
                    visible: h.compact < 8 || index < 2
                    label: modelData[h.compact >= 2 ? 2 : 1]
                    value: h.figure(modelData[0])
                    plus: h.rise(modelData[0])
                    active: h.active
                    delay: (4 + index) * T.staggerMs
                }
            }
        }

        // D. The pulse: signals a minute over the last hour. Detections stand on it in gold,
        // Artemis's own work in her colour, the operator's in white.
        Item {
            id: pulse
            readonly property bool shown: !h.local && h.compact < 4 // else only the room between the two ends
            readonly property bool captioned: h.compact < 1
            readonly property real minW: !shown ? 0 : captioned ? caption.implicitWidth + 8 + 72 : 60
            implicitWidth: minW
            implicitHeight: 23
            Layout.fillWidth: true
            Layout.minimumWidth: minW
            Layout.alignment: Qt.AlignVCenter
            Stat {
                id: caption
                visible: pulse.shown && pulse.captioned
                anchors.verticalCenter: parent.verticalCenter
                label: "SIGNALS"
                value: h.world.pulse.now === null ? "—" : h.world.pulse.now.toLocaleString(Qt.locale("en_US"), "f", 0)
                minValue: 47
                active: h.active
                delay: 8 * T.staggerMs
            }
            Item {
                id: wave
                visible: pulse.shown
                anchors { left: pulse.captioned ? caption.right : parent.left; leftMargin: pulse.captioned ? 8 : 0; right: parent.right; top: parent.top; bottom: parent.bottom }
                readonly property var v: h.world.pulse.values
                readonly property real lo: h.local ? 0 : Math.min.apply(null, v) * 0.96
                readonly property real hi: Math.max.apply(null, v)
                function px(i) { return i / (v.length - 1) * width; }
                // A machine's journal comes in bursts: its height is drawn on a root, so a quiet minute
                // is still told from an empty one beside a busy hour.
                function py(i) {
                    var share = (v[i] - lo) / ((hi - lo) || 1);
                    return height - 2 - (h.local ? Math.sqrt(share) : share) * (height - 7);
                }
                opacity: h.active ? 0.9 : 0
                Behavior on opacity { NumberAnimation { duration: 400 } }
                Glow {
                    anchors.fill: parent
                    glow: T.a(T.azure, 0.8); blur: 0.3; blurMax: 12
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: T.azure; strokeWidth: 1; fillColor: "transparent"
                            PathPolyline {
                                path: {
                                    var out = [];
                                    for (var i = 0; i < wave.v.length; i++) out.push(Qt.point(wave.px(i), wave.py(i)));
                                    return out;
                                }
                            }
                        }
                    }
                }
                Repeater {
                    model: h.world.pulse.ticks
                    Item {
                        readonly property bool detection: modelData.kind === "detection"
                        readonly property color ink: detection ? T.alert : modelData.kind === "artemis" ? T.player : T.white
                        x: Math.round(wave.px(modelData.i))
                        // A detection: a line from the floor to the pulse, a diamond on top.
                        Rectangle { visible: parent.detection; x: 0; y: wave.py(modelData.i); width: 1; height: wave.height - y; color: T.a(T.alert, 0.75) }
                        Rectangle {
                            visible: parent.detection
                            x: -2; y: wave.py(modelData.i) - 3; width: 6; height: 6; rotation: 45
                            color: T.alert
                        }
                        // Artemis's and the operator's work: a mark on the floor.
                        Rectangle { visible: !parent.detection; x: -1; y: wave.height - 3; width: 3; height: 3; color: parent.ink }
                    }
                }
            }
        }

        // E. Artemis: what she is doing, and whether she waits on the operator.
        Item {
            id: artemis
            visible: !h.local
            readonly property string state_: h.world.artemis.state
            readonly property bool waiting: state_ === "waiting"
            readonly property bool away: state_ === "standby"
            readonly property bool working: state_ === "hunting" || state_ === "thinking" || state_ === "acting"
            readonly property real maxW: implicitWidth - stateWord.implicitWidth + longest.implicitWidth + (waiting ? 0 : 21)
            implicitHeight: 29
            implicitWidth: presence.implicitWidth + 24
            Layout.alignment: Qt.AlignVCenter
            Text { textFormat: Text.PlainText; id: longest; visible: false; text: h.stateWords.waiting; font: stateWord.font }
            Chamfer {
                anchors.fill: parent
                cut: 6
                fill: artemis.waiting ? T.a(T.alert, 0.16) : T.a(T.player, 0.07)
                border: artemis.waiting ? T.a(T.alert, 0.85) : T.a(T.player, 0.4)
            }
            Row {
                id: presence
                spacing: 9
                anchors.centerIn: parent
                // Her mark: a diamond that breathes while she works and holds still while she waits.
                Item {
                    width: 12; height: 12
                    anchors.verticalCenter: parent.verticalCenter
                    Glow {
                        anchors.fill: parent
                        glow: T.a(T.player, artemis.away ? 0 : 0.9); blur: 0.6; blurMax: 12
                        Rectangle {
                            x: 1.5; y: 1.5; width: 8; height: 8; rotation: 45
                            color: artemis.away ? "transparent" : T.player
                            border.width: artemis.away ? 1 : 0; border.color: T.player
                            SequentialAnimation on opacity {
                                running: artemis.working && h.active
                                loops: Animation.Infinite
                                alwaysRunToEnd: true
                                NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }
                Decipher {
                    value: "ARTEMIS"
                    active: h.active
                    delay: 9 * T.staggerMs
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: T.font; font.pixelSize: 13; font.weight: 700; font.letterSpacing: 1.6
                    color: T.player
                }
                Decipher {
                    id: stateWord
                    value: h.stateWords[artemis.state_]
                    active: h.active
                    delay: 10 * T.staggerMs
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: T.mono; font.pixelSize: 13; font.weight: 500; font.letterSpacing: 1.4
                    color: artemis.waiting ? T.alert : artemis.away ? T.steel.sky : T.white
                }
                // How many of her proposals wait for the operator.
                Rectangle {
                    visible: artemis.waiting
                    width: 18; height: 18
                    anchors.verticalCenter: parent.verticalCenter
                    color: T.alert
                    Text {
                        textFormat: Text.PlainText
                        text: String(h.world.waitingOnYou)
                        anchors.centerIn: parent
                        renderType: Text.NativeRendering
                        font.family: T.mono; font.pixelSize: 13; font.weight: 700
                        color: T.bg
                    }
                }
            }
        }

        // F. The watch: how long this one has run.
        Stat {
            id: watch
            visible: !h.local && h.compact < 5
            Layout.alignment: Qt.AlignVCenter
            label: h.local ? h.world.watch.name : "WATCH"
            value: h.world.watch.text
            active: h.active
            delay: 11 * T.staggerMs
        }

        // G. The system cluster: sound, settings, the machine.
        Row {
            id: system
            spacing: 10
            Layout.alignment: Qt.AlignVCenter
            // Notices: the bell, and how many came since the list was last open.
            Item {
                id: bell
                // Where the strip is full the number takes the bell's place instead of standing beside it.
                readonly property bool tight: h.unread > 0 && h.compact >= 5
                width: h.unread > 0 && !tight ? 50 : 30; height: 29
                anchors.verticalCenter: parent.verticalCenter
                Accessible.role: Accessible.Button
                Accessible.name: "Notices, " + h.unread + " new"
                Accessible.onPressAction: h.toggleNotices()
                Chamfer { visible: nm.containsMouse || h.unread > 0; anchors.fill: parent; fill: nm.containsMouse ? T.a(T.royal, 0.4) : T.a(T.base, 0.2); border: h.unread > 0 ? T.a(T.mist, 0.85) : T.a(T.azure, 0.5) }
                Icon { visible: !bell.tight; name: h.quiet ? "notices-quiet" : "notices"; x: 7; y: 7; width: 16; height: 16; color: nm.containsMouse || h.unread > 0 ? T.white : T.sky }
                Text { textFormat: Text.PlainText; visible: h.unread > 0; x: bell.tight ? (bell.width - width) / 2 : 28; anchors.verticalCenter: parent.verticalCenter; text: h.unread > 9 ? "9+" : String(h.unread); renderType: Text.NativeRendering; font.family: T.mono; font.pixelSize: 13; font.weight: 500; color: T.white }
                MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: h.toggleNotices() }
            }
            IconButton { icon: "speaker"; label: "Sound"; tool: "sound"; anchors.verticalCenter: parent.verticalCenter }
            IconButton { icon: "cog"; label: "Appearance settings"; tool: "settings"; anchors.verticalCenter: parent.verticalCenter }

            // The machine: three small meters (processor, memory, network). With the pointer on
            // it the shell hangs the figures under it, so nothing in the strip is covered.
            Item {
                id: sys
                visible: h.compact < 6
                property bool open: false
                width: meters.implicitWidth + 22; height: 29
                anchors.verticalCenter: parent.verticalCenter
                Chamfer {
                    anchors.fill: parent
                    fill: sys.open ? T.a(T.royal, 0.4) : T.a(T.base, 0.2)
                    border: sys.open ? T.a(T.mist, 0.9) : T.a(T.azure, 0.5)
                }
                Row {
                    id: meters
                    x: 11
                    spacing: 9
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        textFormat: Text.PlainText
                        text: "SYS"
                        renderType: Text.NativeRendering
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: T.mono; font.pixelSize: 13; font.weight: 500; font.letterSpacing: 1.4
                        color: sys.open ? T.white : T.sky
                    }
                    Row {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: 3
                            Item {
                                width: 3; height: 16
                                Rectangle { anchors.fill: parent; color: T.a(T.azure, 0.3) }
                                Rectangle { visible: h.sysRows[index][2] !== null; width: 3; height: Math.max(1, Math.round(16 * h.sysRows[index][2])); y: 16 - height; color: T.mist }
                            }
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onContainsMouseChanged: {
                        if (containsMouse) h.sysGap = h.width - (sys.mapToItem(h, 0, 0).x + sys.width);
                        sys.open = containsMouse;
                    }
                }
            }
        }

        // H. The clock: the glass's stamp, the world's day and time in UTC. With the pointer on
        // it, the same moment in the machine's own zone.
        Item {
            id: clock
            property bool dim: false
            readonly property bool here: turn.containsMouse
            implicitWidth: Math.max(utcStamp.implicitWidth, localStamp.implicitWidth)
            implicitHeight: 22
            Layout.alignment: Qt.AlignVCenter
            Timer { interval: 500; running: !h.reducedMotion; repeat: true; onTriggered: clock.dim = !clock.dim }
            Stamp { id: utcStamp; time: h.world.clock; zone: "UTC"; shown: !clock.here; from: -1; dim: clock.dim }
            Stamp { id: localStamp; time: h.localClock; zone: h.zoneName; shown: clock.here; from: 1; dim: clock.dim }
            MouseArea { id: turn; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true }
        }
    }
}
