// The doors the operator said belong on this machine ("tcp/22"), and nothing else about it.
import QtQuick
import QtCore

QtObject {
    id: store
    property url location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/artemis/watch.ini"
    readonly property Settings settings: Settings { location: store.location }
    property string saved: "[]"
    Component.onCompleted: saved = settings.value("expectedDoors", "[]")
    readonly property var doors: {
        var list;
        try { list = JSON.parse(saved); } catch (e) { return []; }
        return Array.isArray(list) ? list.filter(function (d) { return /^(tcp|udp)\/\d{1,5}$/.test(d); }).slice(0, 64) : [];
    }
    function toggle(door) {
        if (!/^(tcp|udp)\/\d{1,5}$/.test(door)) return;
        var next = doors.filter(function (d) { return d !== door; });
        if (next.length === doors.length) next.push(door);
        saved = JSON.stringify(next);
        settings.setValue("expectedDoors", saved);
        settings.sync();
    }
}
