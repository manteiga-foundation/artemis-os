// Start: the panel the header's Start button opens (docs/plan.md, Part 2). It unfolds under the
// button: a vertical band that reads ARTEMIS OS, then the tools by group (defense, offense, office
// work, the system), each with its icon. It draws the catalog and what the world holds at this
// minute (world/start.mjs). Office and System use the same registry as Local Apps.
//
// One frame: the band, a rail of groups, the pane of the chosen group's tools. Each group wears a
// hue of its own (Theme.js `groups`) on a night ground, so the estate's blue is one voice of four.
import QtQuick
import "Theme.js" as T
import "world/start.mjs" as World

FocusScope {
    id: s
    property bool open: false
    property var world
    property int minute: 0
    signal close()
    signal chose(string id)
    property var apps: []
    property var pinned: []
    property bool local: false
    property bool reducedMotion: false
    signal launch(string id)
    signal togglePin(string id)
    signal sessionRequest(string action)
    signal openWatch()
    readonly property bool here: world.kind === "local" // this machine, not the sample shift
    property string pendingExit: ""
    Timer { id: expiry; interval: 3500; onTriggered: s.pendingExit = "" }
    Timer { id: doubleClickGuard; interval: 500 }
    function sessionAction(action) {
        if (!open || local) return;
        if (action !== "lock") {
            if (pendingExit !== action) {
                pendingExit = action;
                doubleClickGuard.restart();
                expiry.restart();
                return;
            }
            if (doubleClickGuard.running) return;
        }
        pendingExit = "";
        close();
        sessionRequest(action);
    }
    onQueryChanged: pendingExit = ""
    function switchMode(value) {
        pendingExit = "";
        local = value;
        hint = "";
        field.forceActiveFocus();
    }

    readonly property string bandText: "ARTEMIS OS"
    readonly property int bandW: 40
    readonly property int railW: 174
    readonly property int paneW: 586
    readonly property int paneH: 448
    readonly property int fullW: bandW + railW + paneW
    // Keep a stable top edge and a minimum for the vertical wordmark.
    readonly property int fullH: local ? Math.max(314, Math.min(620, 244 + 50 * shelf.results.length)) : 620
    readonly property real cx: bandW + 16         // the content's left edge
    readonly property real cw: fullW - bandW - 32 // and its width
    readonly property real midY: 124              // where the groups begin
    readonly property real footY: 572

    property string group: "defense"   // the group whose tools the pane shows
    readonly property string query: field.text
    readonly property bool searching: query.trim().length > 0
    readonly property var found: World.search(local ? "" : query, minute, !here)
    property string hint: ""           // the tool under the pointer, in a line
    property string chosen: ""
    property var spots: ({})           // where things are, for the checks in tests/

    function pick(id) {
        pendingExit = "";
        var target = World.destination(id, apps);
        if (target.kind === "missing") {
            hint = World.byId(id).engine + " is not installed or has no visible desktop entry.";
            return;
        }
        if (target.kind === "shelf") {
            field.text = "";
            switchMode(true);
            return;
        }
        chosen = id;
        if (target.kind === "watch") { close(); openWatch(); return; }
        if (target.kind === "app") launch(target.id);
        else chose(id);
        close();
    }
    function show(id) { pendingExit = ""; group = id; hint = ""; }
    function ramp(groupId) { return T.groups[groupId]; } // a group's own hue, dark to light
    // Several rows can show the same tool at once (its group's pane, a search result): each key
    // keeps all of them, and the one on screen answers.
    function mark(key, item) { (spots[key] = spots[key] || []).push(item); }
    function unmark(key, item) {
        var at = (spots[key] || []).indexOf(item);
        if (at >= 0) spots[key].splice(at, 1);
    }
    function spot(key) {
        var all = spots[key] || [];
        for (var i = all.length - 1; i >= 0; i--) {
            var it = all[i];
            if (!it.visible) continue;
            var p = it.mapToItem(s, it.width / 2, it.height / 2);
            return Math.round(p.x) + " " + Math.round(p.y);
        }
        return "";
    }
    onOpenChanged: if (open) {
        local = false;
        if (!reducedMotion) striking.restart();
        field.text = "";
        group = "defense";
        hint = "";
        chosen = "";
        field.forceActiveFocus();
    } else { pendingExit = ""; field.text = ""; }

    // Unfolding: the panel comes down from under the header, as panels do.
    // The neon strikes when the panel opens: a tube's flicker, then steady.
    property real strike: 1
    SequentialAnimation {
        id: striking
        PropertyAction { target: s; property: "strike"; value: 0.35 }
        PauseAnimation { duration: 70 }
        PropertyAction { target: s; property: "strike"; value: 0.9 }
        PauseAnimation { duration: 50 }
        PropertyAction { target: s; property: "strike"; value: 0.2 }
        PauseAnimation { duration: 60 }
        PropertyAction { target: s; property: "strike"; value: 0.7 }
        PauseAnimation { duration: 50 }
        PropertyAction { target: s; property: "strike"; value: 1 }
    }
    property real p: open ? 1 : 0
    Behavior on p { enabled: !s.reducedMotion; NumberAnimation { duration: s.open ? 260 : 170; easing.type: Easing.OutCubic } }

    // ---- parts ----

    component Label: Text {
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        font.family: T.mono; font.pixelSize: 9; font.weight: 500; font.letterSpacing: 1.8
        color: T.azure
    }

    // A tool: its icon, its name, a mark while it is open, a count the world holds, its engine.
    component ToolRow: Item {
        id: tr
        property var tool
        property string tag: "" // search results add the group
        height: 25
        readonly property bool lit: tm.containsMouse
        readonly property var badge: s.world.badges[tool.id]
        readonly property var target: World.destination(tool.id, s.apps)
        readonly property bool running: (s.here ? target.kind === "app" : target.kind === "sample") && s.world.running.indexOf(tool.id) >= 0
        readonly property string engine: target.kind === "missing" ? "NOT INSTALLED" : target.id === "foot" ? "Foot" : target.id === "org.gnome.TextEditor" ? "Text Editor" : tool.engine
        readonly property string line: target.kind === "missing" ? tool.engine + " is not installed or has no visible desktop entry." : (target.kind === "sample" ? "Sample" : engine) + "  //  " + tool.about
        Accessible.role: Accessible.Button
        Accessible.name: tool.name + ", " + line
        Accessible.onPressAction: s.pick(tool.id)
        readonly property var ramp: s.ramp(tool.group)
        Rectangle { anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1; color: tr.lit ? T.a(tr.ramp.royal, 0.38) : "transparent" }
        Rectangle { y: 1; width: 2; height: tr.height - 2; color: tr.ramp.mist; visible: tr.lit }
        Icon { name: tr.tool.id; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; color: tr.lit ? T.white : tr.ramp.sky }
        Text {
            textFormat: Text.PlainText
            id: toolName
            x: 32
            anchors.verticalCenter: parent.verticalCenter
            text: tr.tool.name
            renderType: Text.NativeRendering
            font.family: T.font; font.pixelSize: 12; font.weight: 700; font.letterSpacing: 1.25
            color: tr.lit ? T.white : T.frost
        }
        Rectangle { visible: tr.running; x: toolName.x + toolName.implicitWidth + 7; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 4; color: tr.ramp.mist }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Rectangle {
                visible: tr.badge !== undefined
                width: count.implicitWidth + 8; height: 14
                anchors.verticalCenter: parent.verticalCenter
                color: tr.badge && tr.badge.asks ? T.alert : T.a(T.azure, 0.35)
                Text {
                    textFormat: Text.PlainText
                    id: count
                    anchors.centerIn: parent
                    text: tr.badge ? tr.badge.text : ""
                    renderType: Text.NativeRendering
                    font.family: T.mono; font.pixelSize: 9; font.weight: 500
                    color: tr.badge && tr.badge.asks ? T.bg : T.white
                }
            }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: tr.tag !== "" ? tr.engine + "  //  " + tr.tag + (tr.target.kind === "sample" ? " SIM" : "") : tr.engine
                renderType: Text.NativeRendering
                font.family: T.mono; font.pixelSize: 10
                color: tr.lit ? T.steel.mist : tr.target.kind === "app" ? T.steel.sky : T.steel.azure
            }
        }
        MouseArea {
            id: tm
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: s.hint = tr.line
            onExited: if (s.hint === tr.line) s.hint = ""
            onClicked: s.pick(tr.tool.id)
        }
        property string key: ""
        Component.onCompleted: { key = "tool:" + tool.id; s.mark(key, tr); }
        Component.onDestruction: s.unmark(key, tr)
    }

    // A search result that is not a tool: an asset, a case, the question to Artemis.
    component LineRow: Item {
        id: lr
        property string icon
        property string lead
        property string words
        property string tag: ""
        property color tone: T.sky
        height: 25
        readonly property bool lit: lm.containsMouse
        Rectangle { anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1; color: lr.lit ? T.a(T.royal, 0.38) : "transparent" }
        Icon { name: lr.icon; x: 8; y: 4; width: 16; height: 16; color: lr.lit ? T.white : lr.tone }
        Text {
            textFormat: Text.PlainText
            id: leadText
            x: 32
            anchors.verticalCenter: parent.verticalCenter
            text: lr.lead
            renderType: Text.NativeRendering
            font.family: T.mono; font.pixelSize: 11; font.weight: 500
            color: lr.lit ? T.white : lr.tone
        }
        Text {
            textFormat: Text.PlainText
            x: leadText.x + leadText.implicitWidth + 12
            width: lr.width - x - tagText.implicitWidth - 20
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: lr.words
            renderType: Text.NativeRendering
            font.family: T.font; font.pixelSize: 12
            color: T.frost
        }
        Text {
            textFormat: Text.PlainText
            id: tagText
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: lr.tag
            renderType: Text.NativeRendering
            font.family: T.mono; font.pixelSize: 10
            color: T.azure
        }
        MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
    }

    // One of Artemis's suggestions: a tool and why now. Gold when it waits on the operator.
    component Chip: Item {
        id: chip
        property int slot
        readonly property var sug: s.world.suggestions[slot]
        readonly property var tool: World.byId(sug.tool)
        readonly property bool lit: cm.containsMouse
        Rectangle {
            anchors.fill: parent
            color: chip.sug.asks ? T.a(T.alert, chip.lit ? 0.26 : 0.14) : T.a(T.player, chip.lit ? 0.18 : 0.06)
            border.color: chip.sug.asks ? T.a(T.alert, 0.85) : T.a(T.sky, chip.lit ? 0.85 : 0.4)
        }
        Icon { name: chip.tool.id; x: 10; y: (chip.height - 18) / 2; width: 18; height: 18; color: chip.sug.asks ? T.alert : T.player }
        Text {
            textFormat: Text.PlainText
            x: 38; y: chip.height / 2 - 15
            text: chip.tool.name
            renderType: Text.NativeRendering
            font.family: T.font; font.pixelSize: 12; font.weight: 700; font.letterSpacing: 1.6
            color: chip.sug.asks ? T.alert : T.white
        }
        Text {
            textFormat: Text.PlainText
            x: 38; y: chip.height / 2 + 1
            width: chip.width - 46
            elide: Text.ElideRight
            text: chip.sug.reason
            renderType: Text.NativeRendering
            font.family: T.font; font.pixelSize: 11
            color: T.mist
        }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.pick(chip.tool.id) }
        Component.onCompleted: s.mark("suggestion:" + slot, chip)
    }

    // A group in the list: resting on it, or a click, shows its tools.
    component GroupRow: Item {
        id: gr
        property var g
        height: 44
        readonly property bool on: !s.searching && s.group === g.id
        readonly property bool lit: gm.containsMouse
        readonly property var ramp: s.ramp(g.id)
        Rectangle { x: 8; y: 2; width: gr.width - 16; height: 40; color: gr.on ? T.a(gr.ramp.base, 0.6) : gr.lit ? T.a(gr.ramp.royal, 0.3) : "transparent" }
        Rectangle { x: 8; y: 2; width: 3; height: 40; color: gr.ramp.mist; visible: gr.on }
        Glow {
            x: 22; y: 11; width: 22; height: 22
            visible: gr.on; glow: gr.ramp.sky; blurMax: 12; pad: 10
            Icon { name: "group-" + gr.g.id; width: 22; height: 22; color: T.a(gr.ramp.sky, 0.6) }
        }
        Icon { name: "group-" + gr.g.id; x: 22; y: 11; width: 22; height: 22; color: gr.on || gr.lit ? T.white : gr.ramp.sky }
        Text {
            textFormat: Text.PlainText
            x: 56; y: 6
            text: gr.g.name
            renderType: Text.NativeRendering
            font.family: T.font; font.pixelSize: 13; font.weight: 700; font.letterSpacing: 2.6
            color: gr.on || gr.lit ? T.white : T.frost
        }
        Label { x: 56; y: 26; text: s.here ? World.ready(gr.g, s.apps) + " TOOLS" : gr.g.count + "  /  SAMPLE"; font.letterSpacing: 1.2; color: gr.on ? gr.ramp.mist : gr.ramp.sky }
        Timer { id: rest; interval: 130; onTriggered: if (gm.containsMouse && !s.searching) s.show(gr.g.id) }
        MouseArea {
            id: gm
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: rest.restart()
            onExited: rest.stop()
            onClicked: { field.text = ""; s.show(gr.g.id); }
        }
        Component.onCompleted: s.mark("group:" + g.id, gr)
    }

    component PowerButton: Item {
        id: pb
        property string icon
        property string label
        height: 24
        readonly property bool armed: s.pendingExit === icon
        Accessible.role: Accessible.Button
        Accessible.name: (armed ? "Confirm " : "") + label
        Accessible.onPressAction: s.sessionAction(icon)
        readonly property bool lit: pm.containsMouse
        Rectangle { anchors.fill: parent; color: pb.lit ? T.a(T.royal, 0.4) : T.a(T.base, 0.14); border.color: pb.armed ? T.alert : pb.lit ? T.mist : T.a(T.azure, 0.6) }
        Row {
            anchors.centerIn: parent
            spacing: 7
            Icon { name: pb.icon; width: 11; height: 11; anchors.verticalCenter: parent.verticalCenter; color: pb.lit ? T.white : T.sky }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: pb.armed ? "CONFIRM" : pb.label
                renderType: Text.NativeRendering
                font.family: T.mono; font.pixelSize: 9; font.weight: 500; font.letterSpacing: 1.2
                color: pb.armed ? T.alert : pb.lit ? T.white : T.sky
            }
        }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.sessionAction(pb.icon) }
        Component.onCompleted: s.mark("power:" + icon, pb)
    }

    // ---- the surface ----

    // What is left of the surface around the panel: a click there closes it.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: s.close() }

    // The panel: the band, the search field, Artemis's suggestions, the groups, the footer.
    Item {
        id: menu
        width: s.fullW
        height: s.fullH * s.p
        clip: true
        MouseArea { width: s.fullW; height: s.fullH; acceptedButtons: Qt.AllButtons }
        // Dense glass: a window's text must not print through the lists.
        Frame { width: s.fullW; height: s.fullH; fill: T.bg2; line: T.a(T.azure, 0.8); br: 10 }

        // The band: ARTEMIS OS, read from the bottom up, over the estate's blue.
        Item {
            id: band
            width: s.bandW; height: s.fullH
            Rectangle {
                x: 1; y: 1; width: parent.width - 1; height: parent.height - 2
                gradient: Gradient {
                    GradientStop { position: 0; color: T.deep }
                    GradientStop { position: 1; color: T.base }
                }
            }
            // A ruler on its outer edge, a long mark every fifth.
            Repeater {
                model: Math.max(0, Math.floor((band.height - 12) / 8))
                Rectangle { x: 1; y: 8 + index * 8; width: index % 5 === 0 ? 7 : 3; height: 1; color: T.a(T.sky, index % 5 === 0 ? 0.5 : 0.28) }
            }
            Glow {
                x: (band.width - 18) / 2 + 2; y: 16; width: 18; height: 18
                glow: T.a(T.neon, 0.8); blur: 0.7; blurMax: 14; pad: 12
                Mark { size: 18; ink: T.neon }
            }
            // ARTEMIS OS in white neon: a white core, a tight halo and a wide one around it. It
            // strikes like a tube each time the panel opens.
            Item {
                id: bandWords
                // Attenuate only the shadows. The letter faces stay pure white.
                readonly property real halo: 0.52
                rotation: -90
                transformOrigin: Item.TopLeft
                x: (band.width - height) / 2 + 2
                y: band.height - 20
                width: words.width; height: words.height
                opacity: s.strike
                Glow {
                    anchors.fill: parent
                    glow: T.a(T.neon, 0.85); strength: bandWords.halo; blur: 1; blurMax: 48; pad: 40
                    Glow {
                        anchors.fill: parent
                        glow: T.a(T.neon, 0.9); strength: bandWords.halo; blur: 1; blurMax: 22; pad: 20
                      Glow {
                        anchors.fill: parent
                        glow: T.neon; strength: bandWords.halo; blur: 0.6; blurMax: 10; pad: 10
                        Row {
                            id: words
                            spacing: 9
                            Text {
                                textFormat: Text.PlainText
                                text: "ARTEMIS"
                                renderType: Text.CurveRendering
                                font.family: T.font; font.pixelSize: 21; font.weight: 700; font.letterSpacing: 7
                                color: T.neon
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: "OS"
                                renderType: Text.CurveRendering
                                font.family: T.font; font.pixelSize: 21; font.weight: 300; font.letterSpacing: 7
                                color: T.neon
                            }
                        }
                      }
                    }
                }
            }
        }

        // Keep the neon on the lettering. A steel-blue rule separates the band
        // from the catalogue without washing out the search and section lines.
        Rectangle { x: s.bandW - 1; y: 1; width: 1; height: s.fullH - 2; color: T.mix(T.azure, T.steel.royal, 0.7) }

        // Search, and the line to Artemis.
        Item {
            id: fieldBox
            x: s.cx; y: 14; width: s.cw; height: 30
            Rectangle { anchors.fill: parent; color: T.a(T.base, 0.2); border.color: field.text.length ? T.mist : T.a(T.azure, field.activeFocus ? 0.68 : 0.42) }
            Icon { name: "search"; x: 9; y: 8; width: 14; height: 14; color: field.text.length ? T.white : T.sky }
            Text {
                textFormat: Text.PlainText
                visible: field.text === ""
                x: 32
                anchors.verticalCenter: parent.verticalCenter
                text: s.local ? "Search this machine by name or desktop ID" : s.here ? "Search tools by what they do" : "Search applications, sample tools, assets and cases"
                renderType: Text.NativeRendering
                font.family: T.font; font.pixelSize: 13
                color: T.a(T.sky, 0.75)
            }
            TextInput {
                id: field
                x: 32
                width: parent.width - 50 - askHint.width
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                focus: true
                clip: true
                renderType: Text.NativeRendering
                font.family: T.font; font.pixelSize: 13
                color: T.white
                selectionColor: T.royal
                Keys.onEscapePressed: if (s.pendingExit) s.pendingExit = ""; else if (field.text !== "") field.text = ""; else s.close()
                Keys.onTabPressed: s.switchMode(!s.local)
                Keys.onBacktabPressed: s.switchMode(!s.local)
                Keys.onPressed: event => {
                    if (s.local && event.modifiers === Qt.ControlModifier && event.key >= Qt.Key_1 && event.key <= Qt.Key_4) {
                        event.accepted = true;
                        var shortcut = s.pinned[event.key - Qt.Key_1];
                        if (shortcut && !event.isAutoRepeat) shelf.launch(shortcut.id);
                        return;
                    }
                    if (event.isAutoRepeat && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier)) return;
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (s.local) shelf.choose();
                        else if (s.found.tools.length) s.pick(s.found.tools[0].id);
                    } else if (s.local && event.key === Qt.Key_Down) shelf.move(1);
                    else if (s.local && event.key === Qt.Key_Up) shelf.move(-1);
                    else if (s.local && event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier)) shelf.pin();
                    else return;
                    event.accepted = true;
                }
            }
            Rectangle {
                anchors.centerIn: askHint; width: askHint.width + 10; height: 18
                color: T.a(T.sky, 0.1)
            }
            Row {
                id: askHint
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Label { text: s.local ? "TAB   /   GROUPS" : "TAB   /   LOCAL APPS"; color: T.ice; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea {
                anchors.fill: askHint; anchors.margins: -7; cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button; Accessible.name: s.local ? "Groups" : "Local apps"
                onClicked: s.switchMode(!s.local)
                Accessible.onPressAction: s.switchMode(!s.local)
                Component.onCompleted: s.mark("mode", this)
            }
        }

        // What Artemis would open now.
        Item {
            visible: !s.local
            x: s.cx; y: 54; width: s.cw
            Row {
                spacing: 6
                Icon { name: "artemis"; width: 11; height: 11; color: T.player }
                Label { text: s.here ? "THIS MACHINE   /   WORTH A LOOK" : "SAMPLE SHIFT   /   ARTEMIS SUGGESTS"; color: T.player; y: 0 }
            }
            Repeater {
                model: 3
                Chip {
                    slot: index
                    width: (s.cw - 20) / 3
                    height: 40
                    x: index * (width + 10)
                    y: 18
                }
            }
        }

        // The groups, then what was open last.
        Rectangle { visible: !s.local; x: s.bandW; y: s.midY; width: s.fullW - s.bandW; height: 1; color: T.a(T.azure, 0.45) }
        Column {
            visible: !s.local
            x: s.bandW; y: s.midY + 10; width: s.railW
            Repeater {
                model: World.GROUPS
                GroupRow { g: modelData; width: s.railW }
            }
            Item { width: 1; height: 14 }
            Label { x: 22; text: "SHORTCUTS" }
            Item { width: 1; height: 5 }
            Repeater {
                model: s.world.recent
                Item {
                    id: rr
                    readonly property var tool: World.byId(modelData)
                    readonly property var target: World.destination(tool.id, s.apps)
                    Component.onCompleted: s.mark("recent:" + tool.id, rr)
                    width: s.railW; height: 24
                    Rectangle { x: 8; y: 1; width: rr.width - 16; height: 22; color: rm.containsMouse ? T.a(T.royal, 0.3) : "transparent" }
                    Icon { name: rr.tool.id; x: 25; y: 5; width: 14; height: 14; color: rm.containsMouse ? T.white : s.ramp(rr.tool.group).sky }
                    Text {
                        textFormat: Text.PlainText
                        x: 56
                        anchors.verticalCenter: parent.verticalCenter
                        text: rr.tool.name
                        renderType: Text.NativeRendering
                        font.family: T.font; font.pixelSize: 11; font.weight: 600; font.letterSpacing: 1.4
                        color: rm.containsMouse ? T.white : T.mist
                    }
                    Label {
                        x: 131; anchors.verticalCenter: parent.verticalCenter
                        text: rr.target.kind === "sample" ? s.here ? "" : "SIM" : rr.target.kind === "missing" ? "N/A" : "↗"
                        color: rr.target.kind === "app" ? T.ice : T.steel.sky
                    }
                    MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.pick(rr.tool.id) }
                }
            }
        }
        Rectangle { visible: !s.local; x: s.bandW + s.railW; y: s.midY; width: 1; height: s.footY - s.midY; color: T.a(T.azure, 0.45) }

        // The footer: who is on watch, and leaving.
        Rectangle { visible: !s.local; x: s.bandW; y: s.footY; width: s.fullW - s.bandW; height: 1; color: T.a(T.azure, 0.45) }
        Row {
            visible: !s.local
            x: s.cx; y: s.footY + 16
            spacing: 8
            Icon { name: "operator"; width: 13; height: 13; anchors.verticalCenter: parent.verticalCenter; color: T.sky }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: s.pendingExit ? "ESC  /  CANCEL" : "OPERATOR"
                renderType: Text.NativeRendering
                font.family: T.font; font.pixelSize: 10; font.weight: 700; font.letterSpacing: 1.6
                color: T.azure
            }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: s.pendingExit ? ({ signout: "SIGN OUT?", restart: "RESTART?", shutdown: "SHUT DOWN?" })[s.pendingExit] : s.world.operator.watch + " " + s.world.operator.time
                renderType: Text.NativeRendering
                font.family: T.mono; font.pixelSize: 11; font.weight: 500
                color: T.white
            }
        }
        Grid {
            visible: !s.local
            columns: 4
            spacing: 8
            x: s.fullW - 30 - width
            y: s.footY + 12
            Repeater {
                model: [["lock", "LOCK"], ["signout", "SIGN OUT"], ["restart", "RESTART"], ["shutdown", "SHUT DOWN"]]
                PowerButton { icon: modelData[0]; label: modelData[1]; width: 104 }
            }
        }

        LocalApps {
            id: shelf
            x: s.cx; y: 56; width: s.cw; height: s.fullH - y
            visible: s.local
            apps: s.local && s.open ? s.apps : []; pinned: s.pinned; query: s.query
            onLaunch: id => { s.launch(id); s.close(); }
            onTogglePin: id => s.togglePin(id)
        }

        // The edge of the unfolding.
        Rectangle { y: menu.height - 1; width: menu.width; height: 1; color: T.mist; visible: s.p > 0 && s.p < 1 }
    }
    Rectangle { x: 0; y: 0; width: s.bandW; height: 1; color: T.a(T.mist, 0.5); opacity: s.p }

    // The pane: a group's tools in its sections, or what the search found.
    Item {
        id: pane
        visible: !s.local
        parent: menu // inside the panel's unfolding
        x: s.bandW + s.railW + 1
        y: s.midY + 1
        width: s.paneW - 1
        height: s.paneH - 1
        readonly property var g: World.GROUPS.find(function (x) { return x.id === s.group; })
        readonly property var ramp: s.ramp(s.group)
        readonly property var cols: World.columns(s.group, s.here)
        // Fewer lines stand further apart, up to a comfortable reach; a full column keeps its pitch.
        readonly property int lineH: {
            var most = 0;
            for (var c = 0; c < cols.length; c++) most = Math.max(most, cols[c].reduce(function (n, sec) { return n + sec.tools.length; }, 0));
            var heads = Math.max(cols[0].length, cols[1].length);
            return Math.max(25, Math.min(32, Math.floor((s.paneH - 60 - 52 - 25 * heads) / Math.max(1, most))));
        }
        readonly property real colW: (width - 40 - 18) / 2
        readonly property var kindIcon: ({ workstation: "endpoints", server: "machines", service: "exposure", identity: "identities", cloud: "cloud", network: "connections" })

        Item {
            id: tools
            anchors.fill: parent
            visible: !s.searching
            Icon { name: "group-" + s.group; x: 20; y: 13; width: 26; height: 26; color: pane.ramp.mist }
            Text {
                textFormat: Text.PlainText
                x: 58; y: 9
                text: pane.g.name
                renderType: Text.NativeRendering
                font.family: T.font; font.pixelSize: 15; font.weight: 700; font.letterSpacing: 4
                color: T.white
            }
            Text {
                textFormat: Text.PlainText
                x: 58; y: 30
                text: pane.g.purpose
                renderType: Text.NativeRendering
                font.family: T.font; font.pixelSize: 12
                color: T.mist
            }
            // The engagement the offense tools work within.
            Item {
                visible: s.group === "offense" && s.world.engagement !== null
                anchors.right: parent.right
                anchors.rightMargin: 20
                y: 9
                width: engagement.implicitWidth + 16; height: 19
                Chamfer { anchors.fill: parent; fill: T.a(pane.ramp.base, 0.3); border: T.a(pane.ramp.azure, 0.6) }
                Label {
                    id: engagement
                    anchors.centerIn: parent
                    text: !s.world.engagement ? "" : s.world.engagement.id + "  //  " + s.world.engagement.scope + "  //  UNTIL " + s.world.engagement.until
                    font.letterSpacing: 1
                    color: pane.ramp.sky
                }
            }
            Rectangle { x: 20; y: 56; width: pane.width - 40; height: 1; color: T.a(pane.ramp.azure, 0.24) }
            Repeater {
                model: pane.cols
                Column {
                    id: col
                    x: 20 + index * (pane.colW + 18); y: 60
                    width: pane.colW
                    Repeater {
                        model: modelData
                        Column {
                            width: col.width
                            Item {
                                width: col.width; height: 25
                                Label { id: heading; y: 10; text: modelData.name; font.letterSpacing: 2; color: pane.ramp.azure }
                                Rectangle { x: heading.implicitWidth + 8; y: 15; width: parent.width - x; height: 1; color: T.a(pane.ramp.azure, 0.4) }
                            }
                            Repeater {
                                model: modelData.tools
                                ToolRow { tool: modelData; width: col.width; height: pane.lineH }
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: results
            anchors.fill: parent
            visible: s.searching
            readonly property int n: s.found.tools.length + s.found.assets.length + s.found.cases.length
            Icon { name: "search"; x: 22; y: 15; width: 22; height: 22; color: T.white }
            Text {
                textFormat: Text.PlainText
                x: 58; y: 9
                text: "RESULTS"
                renderType: Text.NativeRendering
                font.family: T.font; font.pixelSize: 15; font.weight: 700; font.letterSpacing: 4
                color: T.white
            }
            Text {
                textFormat: Text.PlainText
                x: 58; y: 30
                text: results.n + " for \u201C" + s.found.query + "\u201D"
                renderType: Text.NativeRendering
                font.family: T.font; font.pixelSize: 12
                color: T.mist
            }
            Column {
                x: 20; y: 60
                width: parent.width - 40
                Item { visible: s.found.tools.length > 0; width: 1; height: 22; Label { y: 8; text: "TOOLS"; font.letterSpacing: 2 } }
                Repeater {
                    model: s.found.tools
                    ToolRow { tool: modelData; width: parent.width; tag: modelData.group.toUpperCase() }
                }
                Item { visible: s.found.assets.length > 0; width: 1; height: 22; Label { y: 8; text: "ESTATE"; font.letterSpacing: 2 } }
                Repeater {
                    model: s.found.assets
                    LineRow { width: parent.width; icon: pane.kindIcon[modelData.kind]; lead: modelData.id; words: modelData.name; tag: (modelData.kind + "  //  " + modelData.team).toUpperCase() }
                }
                Item { visible: s.found.cases.length > 0; width: 1; height: 22; Label { y: 8; text: "CASES"; font.letterSpacing: 2 } }
                Repeater {
                    model: s.found.cases
                    LineRow { width: parent.width; icon: "cases"; lead: modelData.id; words: modelData.text }
                }
                Item { width: 1; height: 8 }
                LineRow { visible: !s.here; width: parent.width; icon: "artemis"; tone: T.player; lead: "ASK ARTEMIS"; words: "\u201C" + s.query.trim() + "\u201D" }
            }
        }

        // The legend occupies the hint line only when no tool or search needs it.
        readonly property bool isLocal: !s.here && (s.group === "office" || s.group === "system")
        readonly property bool showKey: !isLocal && !s.searching && !s.hint && s.world.running.length > 0 && !(s.here && s.group === "offense")
        Rectangle { x: 20; y: pane.height - 33; width: pane.width - 40; height: 1; color: T.a(T.azure, 0.35) }
        Rectangle { visible: pane.showKey; x: 20; y: pane.height - 19; width: 5; height: 5; color: pane.ramp.mist }
        Text {
            textFormat: Text.PlainText
            x: pane.showKey ? 31 : 20; y: pane.height - 25
            width: pane.width - x - 20 - (pane.showKey ? backgroundNote.width + 12 : 0)
            elide: Text.ElideRight
            text: s.hint || (s.searching ? s.here ? "Enter opens the first result." : "Enter selects the first result. SIM entries are samples only." : s.here ? s.group === "offense" ? "Only against systems you are authorised to test." : "A square marks an open application" : pane.isLocal ? "Open an application here. Press Tab to search all local apps or pin one to the rail." : pane.showKey ? "A square marks an open tool in the sample shift" : "")
            renderType: Text.NativeRendering
            font.family: T.font; font.pixelSize: 11
            color: s.hint !== "" ? T.frost : T.a(T.mist, 0.74)
        }
        Text {
            textFormat: Text.PlainText
            id: backgroundNote
            visible: pane.showKey && !s.here; anchors.right: parent.right; anchors.rightMargin: 20
            y: pane.height - 25; text: "Active tools run in the background"
            renderType: Text.NativeRendering
            font.family: T.font; font.pixelSize: 11; color: T.a(T.mist, 0.74)
        }
    }
}
