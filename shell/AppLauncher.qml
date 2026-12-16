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

    function open(id) {
        var e = World.entry(entries, id);
        if (!e) return;
        if (e.runInTerminal) {
            var argv = ["kitty", "--title", e.name, "--"];
            for (var a = 0; a < e.command.length; a++) argv.push(e.command[a]);
            Quickshell.execDetached({ command: argv, workingDirectory: e.workingDirectory });
        } else e.execute();
        opened = id; // dispatch only; a mapped window is the launch proof
    }
}
