// The rail: every window of the desktop along the bottom of the screen, by the workspace it is
// on. Left to right: the key to the Glass; each workspace's number with its windows after it
// (those of the workspace in view carry their titles, the others are tiles); the minimised ones,
// held apart behind a mark of their own. A press brings a window forward, minimises the one in
// use, brings a held one back. What is shown and where is world/windows.mjs; what a press does
// to a window is the compositor's (home/hypr/windows.lua).
import QtQuick
import QtQuick.Effects
import "Theme.js" as T
import "world/windows.mjs" as W

Item {
    id: rail
    property var view: W.rail([], 0, "")
    property real avail: 1340       // the room it may take
    property var icons: ({})        // a window class -> its icon's name ("" when it has none)
    property bool active: true
    property var pinned: []
    signal launch(string id)
    signal order(string code)       // a line for the compositor
    signal pressed()

    readonly property var m: W.measure(view, avail, pinned)
    readonly property var items: W.place(view, m)
    readonly property int gap: 4    // the clear space at the end of each thing's width
    width: m.width
    height: 40
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: T.enterMs } }

    // What is under the pointer is worked out from where the pointer is, not asked of the things
    // drawn: they are made anew whenever a window changes (a title, the one in use), and what is
    // pointed at must outlive that.
    readonly property real px: area.containsMouse ? area.mouseX : -1
    readonly property var hot: {
        if (px < 0) return null;
        for (var i = 0; i < items.length; i++) if (px >= items[i].x && px < items[i].x + items[i].w - gap) return items[i];
        return null;
    }
    function keyOf(it) {
        if (it.kind === "pin") return "pin:" + it.app.id;
        return it.kind === "key" ? "glass" : it.kind === "tab" ? "workspace:" + it.id : it.kind === "heldtab" ? "held" : "window:" + it.address;
    }
    readonly property string hotKey: hot ? keyOf(hot) : ""
    readonly property string pointed: hot && hot.address ? hot.address : "" // the window under the pointer

    function press() {
        var it = hot;
        if (!it || it.kind === "heldtab") return;
        if (it.kind === "key") order(W.lua.glass());
        else if (it.kind === "pin") launch(it.app.id);
        else if (it.kind === "tab") order(W.lua.workspace(it.id));
        else order(W.lua.press(it.address));
        pressed();
    }

    // Where something stands, from the rail's own corner: "glass", "workspace:<id>", "window:<address>".
    function spot(key) {
        for (var i = 0; i < items.length; i++) if (keyOf(items[i]) === key) return [items[i].x + (items[i].w - gap) / 2, height / 2];
        return null;
    }
    function report() {
        return {
            groups: view.groups.map(function (g) { return { id: g.id, here: g.here, windows: g.windows.map(function (w) { return w.address; }) }; }),
            held: view.held.map(function (w) { return w.address; }),
            glass: view.glass, titles: m.titles, slate: m.slate, fits: m.fits, pointed: pointed
        };
    }

    component Label: Text {
        renderType: Text.NativeRendering
        font.family: T.font; font.pixelSize: 11; font.weight: 600
        color: T.mist
    }
    // A lit tube along a thing's top edge: the window in use, the Glass in view.
    component Tube: Glow {
        height: 2
        glow: T.a(T.neon, 0.8); blur: 0.8; blurMax: 14; pad: 12
        Rectangle { anchors.fill: parent; color: T.neon }
    }
    // A window's icon: the application's own, in the rail's light at rest and in its true colours
    // when lit; a window no application answers for wears a plain one.
    component AppIcon: Item {
        id: ai
        property string app
        property bool lit: false
        property color tone: T.mist
        property string name: rail.icons[app] || ""
        width: 16; height: 16
        Image {
            id: art
            anchors.fill: parent
            source: ai.name ? "image://icon/" + ai.name : ""
            sourceSize: Qt.size(64, 64)
            visible: false
        }
        MultiEffect {
            anchors.fill: art; source: art
            visible: art.status === Image.Ready
            colorization: ai.lit ? 0 : 0.85; colorizationColor: ai.tone
            brightness: ai.lit ? 0 : 0.2
        }
        Icon { anchors.fill: parent; visible: art.status !== Image.Ready; name: "software"; color: ai.lit ? T.white : ai.tone }
    }

    Chamfer { anchors.fill: parent; cut: 10; fill: T.a(T.bg2, 0.92); border: T.a(T.azure, 0.5) }

    Repeater {
        model: rail.items
        Item {
            id: it
            required property var modelData
            readonly property var d: modelData
            readonly property bool lit: rail.hotKey === rail.keyOf(d)
            readonly property real w: d.w - rail.gap
            x: d.x; width: d.w; height: rail.height

            // The key to the Glass: to a workspace with nothing on it, and back to the windows.
            Item {
                visible: it.d.kind === "key"
                width: it.w; height: parent.height
                Chamfer {
                    y: 6; width: parent.width; height: 28; cut: 6
                    fill: T.a(T.base, it.lit ? 0.45 : rail.view.glass ? 0.3 : 0.12)
                    border: T.a(rail.view.glass || it.lit ? T.frost : T.azure, rail.view.glass || it.lit ? 0.9 : 0.5)
                }
                Rectangle { // a pane of glass, seen edge on
                    x: 13; y: 15; width: 9; height: 9; rotation: 45
                    color: "transparent"; border.width: 1
                    border.color: rail.view.glass || it.lit ? T.white : T.mist
                }
                Label {
                    x: 31; y: 6; height: 28; verticalAlignment: Text.AlignVCenter
                    text: "GLASS"; font.pixelSize: 10; font.letterSpacing: 1.8
                    color: rail.view.glass || it.lit ? T.white : T.mist
                }
                Tube { visible: rail.view.glass; x: 6; y: 5; width: parent.width - 6 }
            }

            // A shortcut has no window address, preview or focus tube.
            Item {
                visible: it.d.kind === "pin"
                width: it.w; height: parent.height
                Accessible.role: Accessible.Button
                Accessible.name: visible ? "Launch " + it.d.app.name : ""
                Accessible.onPressAction: if (visible) rail.launch(it.d.app.id)
                Rectangle { y: 6; width: parent.width; height: 28; color: T.a(T.royal, it.lit ? 0.42 : 0.14) }
                AppIcon { anchors.centerIn: parent; name: it.d.kind === "pin" ? it.d.app.icon : ""; lit: it.lit }
                Rectangle { x: 14; y: 30; width: 4; height: 2; color: T.ice }
            }

            // A workspace's number, before its windows.
            Item {
                visible: it.d.kind === "tab"
                width: it.w; height: parent.height
                Rectangle { x: 1; y: 12; width: 1; height: 16; color: T.a(T.azure, 0.35) }
                Label {
                    x: 4; width: parent.width - 4; y: 6; height: 28
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    text: it.d.kind === "tab" ? it.d.id : ""
                    font.family: T.mono; font.pixelSize: 11; font.weight: 500
                    color: it.d.here || it.lit ? T.white : T.steel.sky
                }
                Rectangle { visible: it.d.here === true; x: 4 + (parent.width - 4) / 2 - 5; y: 30; width: 10; height: 2; color: T.mist }
            }

            // The mark before the windows held: a window brought down to a line.
            Item {
                visible: it.d.kind === "heldtab"
                width: it.w; height: parent.height
                Rectangle { x: 1; y: 12; width: 1; height: 16; color: T.a(T.steel.azure, 0.5) }
                Rectangle { x: 4 + (parent.width - 4) / 2 - 5; y: 23; width: 10; height: 2; color: T.steel.sky }
            }

            // A window: a slate with its title where there is room, a tile without.
            Item {
                id: win
                visible: it.d.kind === "slate" || it.d.kind === "tile"
                readonly property bool held: it.d.held === true
                readonly property bool inUse: it.d.focused === true
                readonly property var ramp: held ? T.steel : T
                width: it.w; height: parent.height
                Chamfer {
                    y: 6; width: parent.width; height: 28; cut: 6
                    fill: T.a(win.ramp.base, win.inUse ? 0.5 : it.lit ? 0.38 : win.held ? 0.28 : it.d.here ? 0.2 : 0.1)
                    border: T.a(win.inUse || it.lit ? T.frost : win.ramp.azure, win.inUse || it.lit ? 0.9 : it.d.here || win.held ? 0.6 : 0.4)
                }
                AppIcon {
                    x: it.d.kind === "tile" ? Math.round((parent.width - 16) / 2) : 9; y: 12
                    app: win.visible ? it.d.app : ""
                    lit: win.inUse || it.lit
                    tone: win.held ? T.steel.sky : T.mist
                }
                Label {
                    visible: it.d.kind === "slate"
                    x: 32; y: 6; width: parent.width - 40; height: 28
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: it.d.title || ""
                    color: win.inUse || it.lit ? T.white : win.held ? T.steel.sky : T.mist
                }
                Tube { visible: win.inUse; x: 6; y: 5; width: parent.width - 6 }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: rail.hot && rail.hot.kind !== "heldtab" ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: rail.press()
    }
}
