// Why the condition reads as it does: the panel under its word in the header. Each line is one thing
// seen, the source that saw it, the hour, and one next step (world/local.mjs). An open door that
// belongs here can be marked as expected; nothing else is dismissed. The handover copies the same
// facts as text. The sample shift is a rehearsal, entered and left here, and says so.
import QtQuick
import "Theme.js" as T

FocusScope {
    id: p
    property bool open: false
    property var world                  // local.mjs watchAt, or the sample shift's header world
    property var events: []             // the sample shift's own events, newest first
    readonly property bool local: world.kind === "local"
    property bool copied: false
    signal close()
    signal step(string action)
    signal expect(string door)
    signal handover()
    signal rehearse(bool on)

    readonly property var words: ({ unknown: "NO READING", calm: "CALM", watch: "WATCH", alert: "ALERT", engaged: "ENGAGED", containing: "CONTAINING" })
    readonly property var steps: ({ sockets: "CONNECTIONS", journal: "JOURNAL", monitor: "PROCESSES" })
    readonly property color tone: world.level < 0 ? T.steel.sky : T.levels[world.level]
    readonly property var rows: local ? world.reasons.slice(0, 6) : events.slice(0, 5)
    readonly property int more: (local ? world.reasons.length : events.length) - rows.length
    property int at: 0
    property var spots: ({})
    function spot(key) {
        var it = spots[key];
        if (!it || !it.visible) return "";
        var q = it.mapToItem(p, it.width / 2, it.height / 2);
        return Math.round(q.x) + " " + Math.round(q.y);
    }
    onOpenChanged: if (open) { at = 0; copied = false; forceActiveFocus(); }
    onRowsChanged: at = Math.max(0, Math.min(rows.length - 1, at))

    width: 560
    height: sheet.y + sheet.height + 54
    focus: true
    Keys.onPressed: event => {
        var r = rows[at] || null;
        if (event.key === Qt.Key_Escape) close();
        else if (event.key === Qt.Key_Down) at = Math.min(rows.length - 1, at + 1);
        else if (event.key === Qt.Key_Up) at = Math.max(0, at - 1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { if (local && r && r.step) step(r.step); }
        else if (event.key === Qt.Key_E) { if (local && r && r.expect) expect(r.expect); }
        else if (event.key === Qt.Key_C) { if (local) handover(); }
        else return;
        event.accepted = true;
    }

    component Words: Text {
        renderType: Text.NativeRendering; textFormat: Text.PlainText
        font.family: T.font; font.pixelSize: 13; color: T.frost; elide: Text.ElideRight
    }
    component Small: Words { font.family: T.mono; font.pixelSize: 10; font.letterSpacing: 1; color: T.steel.sky }
    component Press: Item {
        id: b
        property string key
        property string label
        property bool lead: false
        signal pressed()
        width: name.implicitWidth + 22; height: 24
        Accessible.role: Accessible.Button; Accessible.name: label
        Accessible.onPressAction: pressed()
        Chamfer { anchors.fill: parent; fill: T.a(hit.containsMouse ? T.royal : T.base, hit.containsMouse ? 0.5 : 0.22); border: hit.containsMouse || b.lead ? T.mist : T.a(T.azure, 0.65) }
        Small { id: name; anchors.centerIn: parent; text: b.label; color: hit.containsMouse || b.lead ? T.white : T.mist }
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pressed() }
        Component.onCompleted: p.spots[key] = b
        Component.onDestruction: if (p.spots[key] === b) delete p.spots[key]
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons } // a press on the panel stays in it
    Frame { anchors.fill: parent; fill: T.bg2; line: T.a(T.azure, 0.8); br: 12 }
    Rectangle { x: 0; y: 0; width: 64; height: 2; color: p.tone }

    Glow {
        x: 20; y: 16; width: word.implicitWidth; height: word.implicitHeight
        glow: T.a(p.tone, 0.5); blur: 0.7; blurMax: 16; pad: 14
        Text { textFormat: Text.PlainText; id: word; text: p.words[p.world.condition]; renderType: Text.NativeRendering; font.family: T.font; font.pixelSize: 21; font.weight: 700; font.letterSpacing: 3.6; color: p.tone }
    }
    Small { anchors.right: parent.right; anchors.rightMargin: 20; y: 25; text: p.local ? (p.world.at ? "THIS MACHINE  //  " + p.world.at : "THIS MACHINE") : "SAMPLE SHIFT  //  REHEARSAL"; color: p.local ? T.ice : T.steel.mist }
    Words { x: 20; y: 49; width: p.width - 40; text: p.local ? p.world.line : "A written morning. Nobody is being attacked and nothing here is measured."; font.pixelSize: 14; color: T.mist }
    Rectangle { x: 20; y: 78; width: p.width - 40; height: 1; color: T.a(T.azure, 0.45) }

    Column {
        id: sheet
        x: 20; y: 84; width: p.width - 40
        Item {
            visible: p.rows.length === 0; width: parent.width; height: 46
            Words { anchors.verticalCenter: parent.verticalCenter; width: parent.width; text: p.world.level < 0 ? "The collector has not answered. The figures return when it does." : "No open door, refused sign-in or failed service was reported."; color: T.steel.mist }
        }
        Repeater {
            model: p.rows.length
            Item {
                id: row
                required property int index
                readonly property var r: p.rows[index] || ({ text: "", level: 0, source: "", utc: "", step: "", id: "" })
                readonly property bool on: p.local && p.at === index
                readonly property color ink: r.level === 2 ? T.alert : T.frost
                width: sheet.width; height: 50
                Rectangle { anchors.fill: parent; anchors.topMargin: 2; anchors.bottomMargin: 2; color: T.a(T.base, row.on ? 0.32 : 0) }
                Rectangle { visible: row.on; y: 2; width: 2; height: 46; color: T.neon }
                Rectangle { x: 14; y: 14; width: 7; height: 7; rotation: 45; color: row.r.level === 2 ? T.alert : "transparent"; border.width: 1; border.color: row.ink; antialiasing: true }
                Words { x: 34; y: 6; width: parent.width - 34 - acts.width - 12; text: row.r.text; font.pixelSize: 14; font.weight: 600; color: row.r.level === 2 ? T.white : T.frost }
                Small { x: 34; y: 28; width: parent.width - 34 - acts.width - 12; text: row.r.source.toUpperCase() + "  //  " + row.r.utc }
                HoverHandler { onHoveredChanged: if (hovered && p.local) p.at = row.index }
                Row {
                    id: acts
                    anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Press { visible: p.local && !!row.r.expect; key: "expect:" + (row.r.expect || row.index); label: "EXPECTED"; onPressed: p.expect(row.r.expect) }
                    Press { visible: p.local && !!p.steps[row.r.step]; key: "step:" + row.r.id; label: p.steps[row.r.step] || ""; lead: row.on; onPressed: p.step(row.r.step) }
                }
            }
        }
        Small { visible: p.more > 0; height: 22; verticalAlignment: Text.AlignVCenter; x: 34; text: "AND " + p.more + " MORE IN THE HANDOVER" }
        Item { width: 1; height: 8 }
        // What answered, and what did not. A gap is drawn as a gap.
        Item {
            visible: p.local; width: parent.width; height: 44
            Rectangle { width: parent.width; height: 1; color: T.a(T.azure, 0.3) }
            Row {
                y: 12; spacing: 0
                Repeater {
                    model: p.local ? p.world.sources.length : 0
                    Item {
                        required property int index
                        readonly property var s: p.local ? p.world.sources[index] : ({ ok: false, name: "" })
                        width: sheet.width / 8; height: 30
                        Rectangle { width: parent.width - 8; height: 3; color: parent.s.ok ? T.a(T.ice, 0.85) : "transparent"; border.width: parent.s.ok ? 0 : 1; border.color: T.steel.azure }
                        Small { y: 9; width: parent.width - 6; font.pixelSize: 8; font.letterSpacing: 0.3; text: parent.s.ok ? parent.s.name : "NO " + parent.s.name; color: parent.s.ok ? T.mist : T.steel.azure }
                    }
                }
            }
        }
    }

    Rectangle { x: 1; y: p.height - 47; width: p.width - 2; height: 1; color: T.a(T.azure, 0.45) }
    Row {
        x: 20; y: p.height - 35; spacing: 8
        Press { visible: p.local; key: "handover"; label: p.copied ? "COPIED" : "COPY HANDOVER"; onPressed: p.handover() }
        Press { key: "rehearse"; label: p.local ? "REHEARSE A SHIFT" : "RETURN TO THIS MACHINE"; lead: !p.local; onPressed: p.rehearse(p.local) }
    }
    Small { visible: p.local; anchors.right: parent.right; anchors.rightMargin: 24; y: p.height - 29; text: "C COPIES   ESC CLOSES"; font.pixelSize: 9; color: T.steel.azure }
}
