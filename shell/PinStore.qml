// Explicit preferences only. Never write the installed index or the search field.
import QtQuick
import QtCore
import "world/start.mjs" as World

QtObject {
    id: store
    required property var apps
    property url location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/artemis/pins.ini"
    readonly property Settings settings: Settings { location: store.location }
    property string saved: "[]"
    Component.onCompleted: saved = settings.value("desktopIds", "[]")
    readonly property var pinned: World.pins(saved, apps)
    function toggle(id) {
        var next = World.togglePin(saved, apps, id);
        if (next === saved) return;
        saved = next;
        settings.setValue("desktopIds", saved);
        settings.sync();
    }
}
