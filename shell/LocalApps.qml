// Start's local shelf. Keyboard focus stays in the search field.
import QtQuick
import "Theme.js" as T
import "world/start.mjs" as World

Item {
    id: shelf
    required property var apps
    required property var pinned
    required property string query
    signal launch(string id)
    signal togglePin(string id)
    readonly property var results: World.matches(apps, query)
    readonly property var current: results[list.currentIndex] || null
    readonly property bool full: pinned.length >= World.PIN_LIMIT
    function move(by) {
        list.currentIndex = Math.max(0, Math.min(results.length - 1, list.currentIndex + by));
    }
    function choose() { if (current) launch(current.id); }
    function pin() { if (current) togglePin(current.id); }
    onResultsChanged: if (list) list.currentIndex = results.length ? 0 : -1

    component Caption: Text {
        font.family: T.mono; font.pixelSize: 11; font.letterSpacing: 1.1
        color: T.mist; textFormat: Text.PlainText; elide: Text.ElideRight
    }
    Caption { text: "PINNED   /   " + shelf.pinned.length + " OF " + World.PIN_LIMIT; y: 4 }
    Row {
        y: 29; spacing: 8
        Repeater {
            model: shelf.pinned
            Rectangle {
                id: shortcut
                required property int index
                required property var modelData
                width: (shelf.width - 24) / 4; height: 42
                color: T.a(T.base, hit.containsMouse ? 0.55 : 0.22)
                border.color: hit.containsMouse ? T.white : T.a(T.azure, 0.6)
                Accessible.role: Accessible.Button
                Accessible.name: "Launch " + modelData.name
                Accessible.onPressAction: shelf.launch(modelData.id)
                Rectangle { x: 1; y: 10; width: 2; height: 22; color: T.ice }
                Caption {
                    x: 13; width: parent.width - 72; anchors.verticalCenter: parent.verticalCenter
                    text: shortcut.modelData.name; color: T.white
                    font.family: T.font; font.pixelSize: 15; font.weight: 600
                }
                Caption {
                    anchors.right: parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter
                    text: "Ctrl+" + (shortcut.index + 1); font.letterSpacing: 0
                }
                MouseArea {
                    id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: shelf.launch(shortcut.modelData.id)
                }
            }
        }
    }
    Caption {
        visible: !shelf.pinned.length; y: 40; color: T.steel.sky
        text: "Pin an application here and on the rail."
        font.family: T.font; font.pixelSize: 14; font.letterSpacing: 0.4
    }
    Rectangle { y: 89; width: parent.width; height: 1; color: T.a(T.azure, 0.5) }
    Caption { y: 106; text: "THIS MACHINE   /   " + shelf.results.length + (shelf.results.length === 1 ? " APPLICATION" : " APPLICATIONS"); color: T.ice }
    Caption { y: 106; anchors.right: parent.right; text: shelf.full ? "UNPIN TO MAKE ROOM" : "DESKTOP ENTRIES" }
    Caption {
        visible: !shelf.results.length; y: 175; anchors.horizontalCenter: parent.horizontalCenter
        text: shelf.apps.length ? "No matching applications" : "No local applications available"
    }
    ListView {
        id: list
        y: 137; width: parent.width; height: shelf.height - y - 47; clip: true
        model: shelf.results
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0; highlightResizeDuration: 0
        delegate: Item {
            id: row
            required property int index
            required property var modelData
            readonly property bool chosen: ListView.isCurrentItem
            readonly property bool saved: shelf.pinned.some(a => a.id === modelData.id)
            width: list.width; height: 50
            Rectangle {
                width: parent.width; height: 47
                color: T.a(T.base, row.chosen ? 0.48 : hover.containsMouse ? 0.26 : 0.08)
            }
            Rectangle { visible: row.chosen; width: 2; height: 47; color: T.neon }
            Image {
                id: art; x: 16; y: 11; width: 24; height: 24; sourceSize: Qt.size(64, 64)
                source: row.modelData.icon ? "image://icon/" + row.modelData.icon : ""
            }
            Icon { anchors.fill: art; visible: art.status !== Image.Ready; name: "software"; color: T.sky }
            Caption {
                x: 54; y: 3; width: row.width - 200; text: row.modelData.name
                font.family: T.font; font.pixelSize: 16; font.weight: 600; font.letterSpacing: 0.6
                color: row.chosen ? T.neon : T.frost
            }
            Caption {
                x: 54; y: 26; width: row.width - 200; text: row.modelData.id + (row.modelData.terminal ? "  /  TERMINAL" : "")
                font.letterSpacing: 0.3; color: row.chosen ? T.frost : T.steel.sky
            }
            MouseArea {
                id: hover; width: parent.width - 110; height: 47; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button; Accessible.name: row.modelData.name
                Accessible.onPressAction: shelf.launch(row.modelData.id)
                onClicked: shelf.launch(row.modelData.id)
            }
            Rectangle {
                x: parent.width - 100; y: 9; width: 88; height: 29
                color: pinHit.containsMouse ? T.royal : "transparent"
                border.color: row.saved ? T.ice : T.azure
                enabled: row.saved || !shelf.full
                opacity: enabled ? 1 : 0.6
                Caption { anchors.centerIn: parent; text: row.saved ? "UNPIN" : "PIN"; color: row.saved ? T.ice : T.white }
                MouseArea {
                    id: pinHit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button; Accessible.name: (row.saved ? "Unpin " : "Pin ") + row.modelData.name
                    Accessible.onPressAction: shelf.togglePin(row.modelData.id)
                    onClicked: { list.currentIndex = row.index; shelf.togglePin(row.modelData.id); }
                }
            }
        }
    }
    Rectangle { y: shelf.height - 42; width: parent.width; height: 1; color: T.a(T.azure, 0.5) }
    Caption { y: shelf.height - 27; text: "↑ ↓  Select      Enter  Open      Ctrl+P  Pin / unpin      Esc  Clear / close" }
}
