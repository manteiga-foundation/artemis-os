// Loaded with a base URL in shell/ by launcher.py. Synthetic entries, no subprocesses.
import QtQuick
import "world/start.mjs" as World
import "world/windows.mjs" as Windows

Rectangle {
    id: scene
    width: 1280; height: 800
    required property url settingsFile
    property string launched: ""
    property var apps: World.localApps([
        { id: "org.gnome.TextEditor", name: "Text Editor", command: ["editor"] },
        { id: "foot", name: "Foot", command: ["foot"] }
    ])
    PinStore { id: store; location: scene.settingsFile; apps: scene.apps }
    readonly property int pinCount: store.pinned.length
    readonly property point shortcut: {
        const p = rail.spot("pin:org.gnome.TextEditor");
        return p ? Qt.point(rail.x + p[0], rail.y + p[1]) : Qt.point(-1, -1);
    }
    Start {
        id: menu; objectName: "menu"; focus: true
        width: fullW; height: fullH; world: World.startAt(621); minute: 621
        apps: scene.apps; pinned: store.pinned
        onLaunch: id => scene.launched = id
        onTogglePin: id => store.toggle(id)
        onClose: open = false
    }
    Rail {
        id: rail; x: 500; y: 740; view: Windows.rail([], 1, "")
        pinned: store.pinned
        onLaunch: id => scene.launched = id
    }
}
