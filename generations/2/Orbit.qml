// Study C. Put the next tool on the Glass's axis, not in a list under Start.
import QtQuick
import "Theme.js" as T
import "world/start.mjs" as World

FocusScope {
    id: orbit
    property bool open: false
    property var apps: []
    property int selected: 0
    readonly property var results: World.matches(apps, field.text)
    signal launch(string id)
    onOpenChanged: if (open) { field.text = ""; field.forceActiveFocus(); }
    visible: open
    function choose(n) {
        if (!results[n]) return;
        launch(results[n].id);
        open = false;
    }
    Frame { anchors.fill: parent; fill: T.a(T.bg2, 0.97); line: T.sky; tl: 26; br: 26 }
    component Label: Text {
        font.family: T.mono; font.pixelSize: 11; font.letterSpacing: 1.4
        color: T.mist; textFormat: Text.PlainText; elide: Text.ElideRight
    }
    Label { x: 28; y: 23; text: "THIS MACHINE   /   " + orbit.results.length; color: T.ice }
    Label { anchors.right: parent.right; anchors.rightMargin: 28; y: 23; text: "↑ ↓  Choose    Enter  Open    Esc  Back" }
    TextInput {
        id: field; y: 55; x: 32; width: parent.width - 64; height: 44; clip: true
        color: T.white; font.family: T.font; font.pixelSize: 28; font.weight: 600
        horizontalAlignment: TextInput.AlignHCenter
        onTextChanged: orbit.selected = 0
        Keys.onUpPressed: orbit.selected = Math.max(0, orbit.selected - 1)
        Keys.onDownPressed: if (orbit.selected + 1 < orbit.results.length) orbit.selected++
        Keys.onReturnPressed: orbit.choose(orbit.selected)
        Keys.onEscapePressed: if (text) text = ""; else orbit.open = false
    }
    Rectangle { x: 32; y: 103; width: parent.width - 64; height: 1; color: T.azure }
    Label { visible: !orbit.results.length; y: 170; anchors.horizontalCenter: parent.horizontalCenter; text: "No matching applications" }
    Repeater {
        model: orbit.results
        Item {
            id: slot
            required property int index
            required property var modelData
            readonly property int delta: index - orbit.selected
            visible: Math.abs(delta) <= 1
            width: 192; height: 120; x: (orbit.width - width) / 2 + delta * 204; y: delta ? 146 : 126
            Frame { anchors.fill: parent; tl: 12; br: 12; fill: T.a(T.base, slot.delta ? 0.14 : 0.52); line: hit.containsMouse ? T.white : slot.delta ? T.azure : T.ice }
            Rectangle { visible: !slot.delta; x: 54; width: 84; height: 2; color: T.neon }
            Icon { name: slot.modelData.symbol; width: 32; height: 32; x: 80; y: 16; color: slot.delta ? T.sky : T.white }
            Label {
                x: 6; width: parent.width - 12; y: 58; horizontalAlignment: Text.AlignHCenter
                font.family: T.font; font.pixelSize: 19; font.weight: 600; color: T.white; text: slot.modelData.name
            }
            Label { y: 91; anchors.horizontalCenter: parent.horizontalCenter; text: slot.delta ? (slot.delta < 0 ? "PREVIOUS" : "NEXT") : "OPEN"; color: T.ice }
            MouseArea {
                id: hit; anchors.fill: parent; hoverEnabled: true
                onClicked: if (slot.delta) orbit.selected = slot.index; else orbit.choose(slot.index)
            }
        }
    }
}
