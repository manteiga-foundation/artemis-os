// One dispatch boundary for Start, the Glass and the rail. Never execute a
// display name, a search string, a stale pin or an unparsed desktop Exec line.
import QtQuick
import Quickshell
import "world/start.mjs" as World

QtObject {
    readonly property var entries: DesktopEntries.applications.values
    readonly property var apps: World.localApps(entries).map(function (app) {
        // The image provider returns a pink placeholder rather than Image.Error
        // for missing artwork. Let the shell's vector fallback handle it.
        if (app.icon && !Quickshell.iconPath(app.icon, true)) app.icon = "";
        return app;
    })
    property string opened: ""
    // What a program is given of the shell's surroundings: the session's palette for Qt, and none of
    // what start-shell.sh sets for the shell alone.
    readonly property var surroundings: ({ QT_QPA_PLATFORMTHEME: Quickshell.env("ARTEMIS_QT_THEME") || null, QT_SCALE_FACTOR: null, QML_IMPORT_PATH: null, ARTEMIS_QT_THEME: null })

    function open(id) {
        var e = World.entry(entries, id);
        if (!e) return;
        if (e.runInTerminal) {
            var argv = ["kitty", "--title", e.name, "--"];
            for (var a = 0; a < e.command.length; a++) argv.push(e.command[a]);
            Quickshell.execDetached({ command: argv, workingDirectory: e.workingDirectory, environment: surroundings });
        } else Quickshell.execDetached({ command: e.command, workingDirectory: e.workingDirectory, environment: surroundings });
        opened = id; // dispatch only; a mapped window is the launch proof
    }
}
