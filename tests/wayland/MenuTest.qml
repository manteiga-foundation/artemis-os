import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "world/start.mjs" as World

ShellRoot {
    id: root
    property bool opened: true
    AppLauncher { id: launcher }
    PinStore { id: pins; apps: launcher.apps }
    FontLoader { source: "fonts/titillium-web-latin-400-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-600-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-700-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-400-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-500-normal.woff" }
    PanelWindow {
        anchors { left: true; top: true }
        implicitWidth: panel.fullW; implicitHeight: panel.fullH
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        visible: root.opened
        Start {
            id: panel; anchors.fill: parent; minute: 621; world: World.startAt(621)
            open: root.opened; apps: launcher.apps; pinned: pins.pinned
            onLaunch: id => launcher.open(id)
            onTogglePin: id => pins.toggle(id)
            onClose: root.opened = false
        }
    }
    IpcHandler {
        target: "test"
        function list(): string { return JSON.stringify(launcher.apps.map(a => a.id)) }
        function group(name: string): void { root.opened = true; panel.show(name); }
        function spot(key: string): string { return panel.spot(key) }
        function state(): string { return JSON.stringify([panel.group, panel.chosen, launcher.opened, root.opened, panel.hint]) }
    }
}
