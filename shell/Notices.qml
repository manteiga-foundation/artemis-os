// What applications announce, drawn (world/notices.mjs decides what stands and for how long). A
// short stack at the right under the header; the bell in the header opens the list. A sender's
// words are plain text here: no markup, no remote picture, no sound of its own.
import QtQuick
import "Theme.js" as T
import "world/notices.mjs" as World

Item {
    id: n
    required property var box
    property real now: 0
    property bool listing: false        // the whole list, asked for from the header
    property var icons: ({})            // a notice's id -> an icon name that exists
    signal act(int id, string action)
    signal dismiss(int id)
    signal empty()
    signal quiet(bool on)
    signal closeList()

    readonly property var items: listing ? box.kept.slice(0, 7) : World.standing(box, now)
    readonly property int over: listing ? Math.max(0, box.kept.length - 7) : World.waiting(box, now)
    property var spots: ({})
    function spot(key) {
        var it = spots[key];
        if (!it || !it.visible) return "";
        var q = it.mapToItem(n, it.width / 2, it.height / 2);
        return Math.round(q.x) + " " + Math.round(q.y);
    }
    width: 372
    height: pile.height + (listing ? 86 : over ? 20 : 0)

    component Words: Text {
        renderType: Text.NativeRendering; textFormat: Text.PlainText; elide: Text.ElideRight
        font.family: T.font; font.pixelSize: 13; color: T.frost
    }
    component Small: Words { font.family: T.mono; font.pixelSize: 10; font.letterSpacing: 0.8; color: T.steel.sky }
    component Press: Item {
        id: b
        property string key
        property string label
        signal pressed()
        width: name.implicitWidth + 20; height: 22
        Accessible.role: Accessible.Button; Accessible.name: label
        Accessible.onPressAction: pressed()
        Chamfer { anchors.fill: parent; fill: T.a(hit.containsMouse ? T.royal : T.base, hit.containsMouse ? 0.5 : 0.24); border: hit.containsMouse ? T.mist : T.a(T.azure, 0.6) }
        Small { id: name; anchors.centerIn: parent; text: b.label; color: hit.containsMouse ? T.white : T.mist }
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pressed() }
        Component.onCompleted: n.spots[key] = b
        Component.onDestruction: if (n.spots[key] === b) delete n.spots[key]
    }

    // The list's own frame; the stack has none, each notice stands by itself.
    Frame { visible: n.listing; anchors.fill: parent; fill: T.bg2; line: T.a(T.azure, 0.8); br: 12 }
    Item {
        visible: n.listing
        width: parent.width; height: 44
        Text { x: 18; y: 12; text: "NOTICES"; renderType: Text.NativeRendering; font.family: T.font; font.pixelSize: 14; font.weight: 700; font.letterSpacing: 3; color: T.white }
        Small { anchors.right: parent.right; anchors.rightMargin: 18; y: 16; text: n.box.kept.length ? n.box.kept.length + " THIS SESSION" : "NONE THIS SESSION" }
        Rectangle { x: 18; y: 40; width: parent.width - 36; height: 1; color: T.a(T.azure, 0.45) }
    }

    Column {
        id: pile
        y: n.listing ? 44 : 0
        width: parent.width
        spacing: n.listing ? 0 : 8
        Repeater {
            model: n.items.length
            Item {
                id: card
                required property int index
                readonly property var d: n.items[index] || ({ id: 0, app: "", title: "", body: "", at: 0, critical: false, actions: [] })
                readonly property color edge: d.critical ? T.alert : T.azure
                width: pile.width
                height: Math.max(56, 40 + (body.visible ? body.height + 2 : 0) + (acts.visible ? 30 : 0) + 8)
                Frame { visible: !n.listing; anchors.fill: parent; fill: T.a(T.bg2, 0.97); line: T.a(card.edge, card.d.critical ? 0.95 : 0.75); br: 10 }
                Rectangle { visible: !n.listing; x: 0; y: 0; width: 44; height: 2; color: card.d.critical ? T.alert : T.mist }
                Rectangle { visible: n.listing && card.index > 0; x: 18; width: parent.width - 36; height: 1; color: T.a(T.azure, 0.22) }
                AppMark { x: 18; y: 15; size: 20; icon: n.icons[card.d.id] || ""; fallback: "messages"; lit: whole.hovered; tone: card.d.critical ? T.alert : T.mist }
                Words { x: 52; y: 9; width: parent.width - 52 - 66; text: card.d.title; font.pixelSize: 14; font.weight: 600; color: T.white }
                Small { x: 52; y: 29; width: parent.width - 52 - 20; text: card.d.app.toUpperCase() + (card.d.critical ? "  //  NEEDS YOU" : ""); font.pixelSize: 9; color: card.d.critical ? T.alert : T.steel.sky }
                Small { anchors.right: parent.right; anchors.rightMargin: whole.hovered ? 40 : 16; y: 12; text: World.hour(card.d.at) }
                Words { id: body; visible: text !== ""; x: 52; y: 45; width: parent.width - 52 - 20; text: card.d.body; wrapMode: Text.Wrap; maximumLineCount: n.listing ? 2 : 3; color: T.mist }
                Row {
                    id: acts
                    visible: card.d.actions.length > 0
                    x: 52; y: 47 + (body.visible ? body.height + 4 : 0); spacing: 8
                    Repeater {
                        model: card.d.actions
                        Press { required property var modelData; key: "act:" + card.d.id + ":" + modelData.id; label: modelData.text.toUpperCase(); onPressed: n.act(card.d.id, modelData.id) }
                    }
                }
                HoverHandler { id: whole }
                Item {
                    id: shut
                    visible: whole.hovered
                    anchors.right: parent.right; anchors.rightMargin: 12; y: 8; width: 20; height: 20
                    Rectangle { anchors.centerIn: parent; width: 13; height: 1.4; rotation: 45; color: sm.containsMouse ? T.white : T.mist; antialiasing: true }
                    Rectangle { anchors.centerIn: parent; width: 13; height: 1.4; rotation: -45; color: sm.containsMouse ? T.white : T.mist; antialiasing: true }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.dismiss(card.d.id) }
                    Component.onCompleted: n.spots["shut:" + card.d.id] = card
                }
            }
        }
    }
    Small { visible: !n.listing && n.over > 0; y: pile.height + 5; x: 4; text: n.over + " MORE IN THE LIST" }
    Row {
        visible: n.listing
        x: 18; y: n.height - 32; spacing: 8
        Press { key: "quiet"; label: n.box.quiet ? "QUIET IS ON" : "QUIET"; onPressed: n.quiet(!n.box.quiet) }
        Press { visible: n.box.kept.length > 0; key: "clear"; label: "CLEAR"; onPressed: n.empty() }
    }
    Small { visible: n.listing && n.over > 0; anchors.right: parent.right; anchors.rightMargin: 18; y: n.height - 26; text: "+" + n.over; }
}
