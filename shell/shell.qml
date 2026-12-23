//@ pragma NativeTextRendering
// Artemis Cyber Defense: the shell. Surfaces: the Glass (the desktop itself, under every window),
// the header (top), the Start panel it opens, the rail of windows (bottom) with the picture of a
// window it shows when pointed at, the command card (bottom right, autohide), the reasons under the
// condition, notices, the level a key just changed and a request for administrator access. The Glass
// shows this machine, read from the machine itself (world/machine.mjs); so do the header and Start
// (world/local.mjs), until the operator rehearses the sample shift.
// It runs as the Quickshell config "artemis" (home/hypr/start-shell.sh; scripts/shell.sh from the
// Mac) and is driven while it runs through the functions of the IpcHandler below:
//   quickshell ipc -c artemis call artemis moment developing
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.Polkit
import Quickshell.Wayland
import "Theme.js" as T
import "world/header.mjs" as World
import "world/local.mjs" as Local
import "world/notices.mjs" as Announced
import "world/scenario.mjs" as Scenario
import "world/start.mjs" as StartWorld
import "world/windows.mjs" as Windows

ShellRoot {
    id: root
    property bool active: false

    FontLoader { source: "fonts/titillium-web-latin-300-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-400-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-600-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-700-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-400-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-500-normal.woff" }

    Timer { interval: 150; running: true; onTriggered: root.active = true }

    // What the header and Start speak of: this machine on watch, or the sample shift. The sample is
    // entered on purpose (the panel under the condition, or `moment` and `minute` over IPC).
    property bool rehearsing: false
    WatchStore { id: expected }
    readonly property var localWorld: Local.watchAt(glass.state, glass.brief, glass.reading, expected.doors, glass.now)
    readonly property var shift: rehearsing ? World.headerAt(minute) : localWorld

    // The sample's clock: minutes since midnight. Playing, one scenario minute passes each second
    // and the morning starts over when it ends; a named moment holds it still.
    property int minute: Scenario.SCENARIO.start + 40
    property int speed: 1
    readonly property var world: shift
    Timer {
        interval: 1000; repeat: true; running: root.rehearsing && root.speed > 0
        onTriggered: root.minute = root.minute + root.speed > Scenario.SCENARIO.end ? Scenario.SCENARIO.start + 40 : root.minute + root.speed
    }

    readonly property var startWorld: rehearsing ? StartWorld.startAt(minute) : Local.startFrom(localWorld, clients.map(function (c) { return c["class"]; }))
    readonly property bool reducedMotion: Quickshell.env("ARTEMIS_REDUCED_MOTION") === "1"
    readonly property var localApps: glass.launcher.apps
    PinStore { id: shortcuts; apps: root.localApps }

    // The machine's own zone: minutes east of UTC and its short name (the clock turns to it).
    readonly property int zoneOffset: -new Date().getTimezoneOffset()
    readonly property string zoneName: Qt.formatDateTime(new Date(), "t")

    property int headerWidth: 0 // the header's width under test (0: the screen's)

    // The Glass. It lives while nothing covers it and rests under any window.
    property bool glassStill: false // its swing held (sheets, checks)
    property int glassW: 0          // its size under test (0: the screen's)
    property int glassH: 0
    readonly property bool glassCovered: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.toplevels.values.length > 0 : false

    // The windows, as the compositor tells of them (each one's entry of `hyprctl clients`), asked
    // anew a moment after anything happens on the desktop; what the rail shows of them.
    readonly property var clients: Hyprland.toplevels.values.map(function (t) { return t.lastIpcObject; }).filter(function (o) { return o && o.address; })
    readonly property string windowInUse: Hyprland.activeToplevel ? "0x" + Hyprland.activeToplevel.address : ""
    readonly property var railView: Windows.rail(clients, Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0, windowInUse)
    // Asked once things pause, and at the latest a quarter of a second after they began: a recording
    // sends hundreds of events a second, and a title that never rests leaves no pause either.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name.indexOf("screencast") === 0) return; // says nothing about a window
            windowsAsk.restart();
            if (!windowsLatest.running) windowsLatest.start();
        }
    }
    Timer { id: windowsAsk; interval: 40; running: true; onTriggered: { windowsLatest.stop(); Hyprland.refreshToplevels(); } }
    Timer { id: windowsLatest; interval: 250; onTriggered: Hyprland.refreshToplevels() }
    // An order to the compositor: a line of Lua (world/windows.mjs `lua`).
    function order(code) { Quickshell.execDetached(["hyprctl", "eval", code]); }

    // A window's icon is its application's, where an installed one answers for its class.
    readonly property var appEntries: DesktopEntries.applications.values.map(function (e) { return { id: e.id, icon: e.icon, startupClass: e.startupClass }; })
    readonly property var railIcons: {
        var out = {};
        for (var i = 0; i < clients.length; i++) {
            var cls = clients[i]["class"] || "";
            if (cls in out) continue;
            var name = Windows.icon(cls, appEntries) || cls;
            out[cls] = name && Quickshell.iconPath(name, true) ? name : "";
        }
        return out;
    }

    // The picture of a window, above its place on the rail: it opens when the pointer has rested
    // there a moment, follows the pointer along the rail, and folds once the pointer is on
    // neither the rail's windows nor the picture.
    readonly property int railRoom: 48     // the rail's band: its height and the space under it
    property string railPreview: ""        // the window shown
    property bool overPreview: false
    readonly property var previewInfo: railPreview ? Windows.preview(railView, railPreview) : null
    readonly property var previewClient: clients.find(function (c) { return c.address === root.railPreview; }) || null
    readonly property var previewWindow: {
        var t = Hyprland.toplevels.values.find(function (x) { return "0x" + x.address === root.railPreview; });
        return t ? t.wayland : null;
    }
    readonly property real previewX: {
        var it = rail.items.find(function (i) { return i.address === root.railPreview; });
        var mid = it ? rail.x + it.x + (it.w - rail.gap) / 2 : railWin.width / 2;
        return Math.round(Math.max(8, Math.min(railWin.width - preview.width - 8, mid - preview.width / 2)));
    }
    onRailViewChanged: if (railPreview && !Windows.preview(railView, railPreview)) railPreview = "" // its window is gone
    onRailPreviewChanged: if (!railPreview) overPreview = false
    onOverPreviewChanged: overPreview ? previewFold.stop() : previewFold.restart()
    Timer { id: previewOpen; interval: 380; onTriggered: if (rail.pointed) root.railPreview = rail.pointed }
    Timer { id: previewFold; interval: 400; onTriggered: if (!rail.pointed && !root.overPreview) root.railPreview = "" }

    // Start: `startOpen` is what was asked for; its surfaces stay mapped while the panel folds.
    property bool startOpen: false
    function browseApps() { startOpen = true; startPanel.switchMode(true); }
    property bool startMapped: false
    onStartOpenChanged: if (startOpen) { startMapped = true; watchOpen = false; listOpen = false; } else startFold.restart()
    Timer { id: startFold; interval: 200; onTriggered: if (!root.startOpen) root.startMapped = false }

    IpcHandler {
        target: "artemis"
        function moment(name: string): string { root.rehearsing = true; root.speed = 0; root.minute = Scenario.MOMENTS[name]; return root.world.condition; }
        function minute(n: int): string { root.rehearsing = true; root.speed = 0; root.minute = n; return root.world.condition; }
        function play(perSecond: int): void { root.rehearsing = true; root.speed = perSecond; }
        function local(): string { root.rehearsing = false; root.speed = 1; return root.world.condition; }
        function watchPanel(): bool { root.watchOpen = !root.watchOpen; return root.watchOpen; }
        function watchSpot(key: string): string { return watchSheet.spot(key); }
        function handover(): string { return Local.handover(root.localWorld); }
        function noticeList(): bool { root.listOpen = !root.listOpen; return root.listOpen; }
        function noticeSpot(key: string): string { return noticePile.spot(key); }
        function quiet(on: bool): void { root.box = Announced.quiet(root.box, on); }
        function level(what: string, percent: int): void { root.showLevel(what === "light" ? "light" : "sound", percent / 100); }
        function work(what: string): void { if (what === "enter") glass.workGo(); else glass.workStep(what === "previous" ? -1 : 1); }
        function deaf(on: bool): void { glass.deaf = on; }
        function width(px: int): void { root.headerWidth = px; }
        function zones(): string { return header.zones(); }
        function start(): bool { root.startOpen = !root.startOpen; return root.startOpen; }
        function apps(): void { root.browseApps(); }
        function pin(on: bool): void { root.cardPinned = on; }
        function group(id: string): void { startPanel.show(id); }
        function still(on: bool): void { root.glassStill = on; }
        function glassDry(on: bool): void { glass.dry = on; }
        function glassMode(name: string): void { glass.selectCentre(name); }
        function glassSize(w: int, h: int): void { root.glassW = w; root.glassH = h; }
        function glassSpot(key: string): string { return glass.spot(key); }
        function spot(key: string): string { return startPanel.spot(key); }
        // Where something on the rail is on screen: glass, workspace:<id>, window:<address>, or,
        // on the picture of a window, preview:<action>.
        function railSpot(key: string): string {
            var onPicture = key.indexOf("preview:") === 0;
            var p = onPicture ? preview.spot(key.slice(8)) : rail.spot(key);
            if (!p) return "";
            var top = railWin.screen.height - root.railRoom;
            return onPicture ? Math.round(root.previewX + p[0]) + " " + Math.round(top - preview.height + p[1])
                             : Math.round(rail.x + p[0]) + " " + Math.round(top + p[1]);
        }
        function read(): string {
            return JSON.stringify({
                rehearsing: root.rehearsing,
                watch: { open: root.watchOpen, line: root.localWorld.line, condition: root.localWorld.condition, reasons: root.localWorld.reasons.map(function (r) { return r.id; }),
                         gaps: root.localWorld.sources.filter(function (s) { return !s.ok; }).map(function (s) { return s.id; }), doors: root.localWorld.doors, peers: root.localWorld.peers,
                         refused: root.localWorld.refused, signals: root.localWorld.pulse.now, expected: expected.doors },
                notices: { list: root.listOpen, unread: root.box.unread, quiet: root.box.quiet, kept: root.box.kept.length, serving: true, words: glass.dry ? root.box.kept.slice(0, 3).map(function (n) { return { title: n.title, body: n.body }; }) : [],
                           standing: Announced.standing(root.box, root.noticeNow).map(function (n) { return n.id; }) },
                level: root.world.level, shown: levelBar.shown ? levelBar.what + " " + levelBar.figure : "", authority: { registered: agent.isRegistered, asking: agent.isActive, account: agent.flow && agent.flow.selectedIdentity ? agent.flow.selectedIdentity.string : "", accounts: agent.flow ? agent.flow.identities.length : 0, refused: authority.failed },
                minute: root.minute, condition: root.world.condition,
                artemis: root.world.artemis.state, waiting: root.world.waitingOnYou,
                startOpen: root.startOpen, cardPinned: root.cardPinned,
                sys: { open: header.sysOpen, status: header.reading.status, utc: header.reading.utc,
                       rows: header.sysRows.map(function (r) { return r[0] + " " + r[1]; }) },
                clock: { shown: header.clockHere ? "local" : "utc", text: header.clockText, zone: root.zoneName },
                glass: glass.report(),
                rail: Object.assign(rail.report(), {
                    box: [rail.x, railWin.screen.height - root.railRoom, rail.width, rail.height],
                    preview: root.railPreview, pictured: preview.hasPicture,
                    picture: root.railPreview ? [root.previewX + preview.picX, railWin.screen.height - root.railRoom - preview.height + preview.picY, preview.picW, preview.picH] : []
                }),
                start: {
                    open: root.startOpen, band: startPanel.bandText, size: [startPanel.fullW, startPanel.fullH],
                    applications: root.localApps.length, group: startPanel.group, query: startPanel.local ? "" : startPanel.query, chosen: startPanel.chosen,
                    tools: startPanel.found.tools.map(function (t) { return t.id; }),
                    assets: startPanel.found.assets.map(function (a) { return a.id; }),
                    cases: startPanel.found.cases.map(function (c) { return c.id; }),
                    suggestions: root.startWorld.suggestions.map(function (x) { return x.tool; })
                }
            });
        }
    }

    // The Glass: the background layer, the whole screen (the header draws over its top edge).
    PanelWindow {
        WlrLayershell.namespace: "artemis-glass"
        WlrLayershell.layer: WlrLayer.Background
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: T.bg
        Glass {
            id: glass
            width: root.glassW > 0 ? root.glassW : parent.width
            height: root.glassH > 0 ? root.glassH : parent.height
            active: root.active
            live: !root.glassCovered
            footroom: root.railRoom
            still: root.glassStill
            onBrowseApps: root.browseApps()
            watch: root.localWorld
            onOpenWatch: root.watchOpen = true
            clients: root.clients
            icons: root.railIcons
            reducedMotion: root.reducedMotion
            toplevels: Hyprland.toplevels.values.map(function (t) { return { address: "0x" + t.address, wayland: t.wayland }; })
            onEnter: address => root.order(Windows.lua.enter(address))
        }
    }

    PanelWindow {
        WlrLayershell.namespace: "artemis-header"
        WlrLayershell.layer: WlrLayer.Top
        anchors { top: true; left: true; right: true }
        implicitHeight: 46
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 46
        color: "transparent"
        Header {
            id: header
            x: 14; y: 0
            width: root.headerWidth > 0 ? root.headerWidth - 28 : parent.width - 28
            active: root.active
            reducedMotion: root.reducedMotion
            world: root.world
            localClock: root.rehearsing ? World.clockAt(root.minute, root.zoneOffset) : Local.clockAt(glass.now, root.zoneOffset)
            watchOpen: root.watchOpen
            unread: root.box.unread
            quiet: root.box.quiet
            onToggleWatch: root.watchOpen = !root.watchOpen
            onToggleNotices: root.listOpen = !root.listOpen
            reading: glass.reading
            zoneName: root.zoneName
            startOpen: root.startOpen
            onToggleStart: root.startOpen = !root.startOpen
            onOpenTool: tool => {
                var target = StartWorld.destination(tool, root.localApps);
                if (target.kind === "app") {
                    root.startOpen = false;
                    glass.open(target.id);
                } else {
                    root.startOpen = true;
                    startPanel.switchMode(false);
                    startPanel.show("system");
                    startPanel.pick(tool);
                }
            }
        }
    }

    // The machine's figures, hung under its cell in the header while the pointer is on it.
    PanelWindow {
        visible: header.sysOpen
        WlrLayershell.namespace: "artemis-sys"
        WlrLayershell.layer: WlrLayer.Top
        anchors { top: true; right: true }
        margins { right: 14 + header.sysGap; top: 2 }
        implicitWidth: 340
        implicitHeight: 116
        exclusionMode: ExclusionMode.Normal
        color: "transparent"
        Item {
            anchors.fill: parent
            Chamfer { anchors.fill: parent; cut: 10; fill: T.a(T.deep, 0.97); border: T.a(T.azure, 0.8) }
            Rectangle { x: parent.width - 32; y: 0; width: 32; height: 2; color: T.mist }
            Column {
                x: 16; y: 15
                spacing: 8
                Text {
                    textFormat: Text.PlainText
                    text: "THIS MACHINE  /  " + header.reading.status + "  " + header.reading.utc
                    font.family: T.mono; font.pixelSize: 11; color: T.ice
                }
                Repeater {
                    model: 3
                    Row {
                        id: line
                        readonly property var r: header.sysRows[index]
                        spacing: 10
                        Text {
                            textFormat: Text.PlainText
                            text: line.r[0]
                            width: 30
                            anchors.verticalCenter: parent.verticalCenter
                            renderType: Text.NativeRendering
                            font.family: T.font; font.pixelSize: 10; font.weight: 600; font.letterSpacing: 1.6
                            color: T.azure
                        }
                        Text {
                            textFormat: Text.PlainText
                            text: line.r[1]
                            width: 190
                            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
                            anchors.verticalCenter: parent.verticalCenter
                            renderType: Text.NativeRendering
                            font.family: T.mono; font.pixelSize: 12; font.weight: 500
                            color: T.white
                        }
                        Item {
                            width: 64; height: 3
                            anchors.verticalCenter: parent.verticalCenter
                            Rectangle { anchors.fill: parent; color: T.a(T.azure, 0.3) }
                            Rectangle { visible: line.r[2] !== null; width: Math.max(1, Math.round(parent.width * line.r[2])); height: 3; color: T.mist }
                        }
                    }
                }
            }
        }
    }

    // The reasons under the condition (WatchPanel.qml). A press anywhere else closes it.
    property bool watchOpen: false
    onWatchOpenChanged: if (watchOpen) { startOpen = false; listOpen = false; }
    Process {
        id: clip
        property string text: ""
        command: ["wl-copy"]
        stdinEnabled: true
        onStarted: { write(text); stdinEnabled = false; }
        onExited: code => { stdinEnabled = true; watchSheet.copied = code === 0; }
    }
    PanelWindow {
        visible: root.watchOpen || root.listOpen
        WlrLayershell.namespace: "artemis-panel-away"
        WlrLayershell.layer: WlrLayer.Top
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        color: Qt.rgba(0, 0, 0, 1 / 255)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: { root.watchOpen = false; root.listOpen = false; } }
    }
    PanelWindow {
        visible: root.watchOpen
        WlrLayershell.namespace: "artemis-watch"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.watchOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { top: true; left: true }
        margins { left: Math.max(14, Math.min(width > 0 && screen ? screen.width - watchSheet.width - 14 : 14, 14 + header.conditionX - 20)); top: 2 }
        implicitWidth: watchSheet.width
        implicitHeight: watchSheet.height
        exclusionMode: ExclusionMode.Normal
        color: "transparent"
        WatchPanel {
            id: watchSheet
            open: root.watchOpen
            world: root.shift
            events: root.rehearsing ? Scenario.SCENARIO.events.filter(function (e) { return e.at <= root.minute; }).reverse().map(function (e, i) {
                return { id: "sample:" + i, text: e.text, level: e.kind === "detection" && e.severity > 2 ? 2 : 1, source: "Sample " + e.kind, utc: ("0" + Math.floor(e.at / 60)).slice(-2) + ":" + ("0" + e.at % 60).slice(-2) + " UTC", step: "" };
            }) : []
            onClose: root.watchOpen = false
            onStep: action => { root.watchOpen = false; glass.act(action); }
            onExpect: door => expected.toggle(door)
            onHandover: { clip.text = Local.handover(root.localWorld); clip.running = true; }
            onRehearse: on => { root.rehearsing = on; if (on) { root.minute = Scenario.SCENARIO.start + 40; root.speed = 1; } }
        }
    }

    // Notices: this shell is the session's org.freedesktop.Notifications. The box holds plain words
    // for as long as the session lasts (world/notices.mjs); the server keeps the live objects only so
    // that an action can be answered.
    property var box: Announced.empty()
    property bool listOpen: false
    onListOpenChanged: { if (listOpen) { watchOpen = false; startOpen = false; } box = Announced.read(box); }
    property real noticeNow: Date.now()
    Timer { interval: 250; repeat: true; running: Announced.standing(root.box, root.noticeNow).length > 0; onTriggered: if (!noticeHover.hovered) root.noticeNow = Date.now() }
    function live(id) { return server.trackedNotifications.values.find(function (n) { return n.id === id; }) || null; }
    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            root.announce(n);
            // A sender that uses its own number again changes this object in place, without a word here.
            var again = function () { root.renew(n.id); };
            [n.summaryChanged, n.bodyChanged, n.urgencyChanged, n.actionsChanged, n.expireTimeoutChanged].forEach(function (s) { s.connect(again); });
            n.closed.connect(function (reason) { if (reason === NotificationCloseReason.CloseRequested) root.box = Announced.remove(root.box, n.id); });
        }
    }
    // Several words of one notice change together: they are read once, when all have.
    property var renewed: []
    function renew(id) { if (renewed.indexOf(id) < 0) renewed.push(id); Qt.callLater(readAgain); }
    function readAgain() {
        var ids = renewed;
        renewed = [];
        ids.forEach(function (id) { var n = root.live(id); if (n) root.announce(n); });
    }
    function announce(n) {
            root.noticeNow = Date.now();
            // notify-send names its icon in the image hint; a picture sent as data is not drawn.
            var hinted = String(n.image || "").indexOf("image://icon/") === 0 ? String(n.image).slice(13).split("?")[0] : "";
            var named = [n.appIcon, hinted, n.desktopEntry].find(function (i) { return i && i.indexOf("/") < 0 && Quickshell.iconPath(i, true); }) || "";
            root.box = Announced.add(root.box, {
                id: n.id, app: n.appName, title: n.summary, body: n.body, icon: named, timeout: n.expireTimeout,
                urgency: n.urgency === NotificationUrgency.Critical ? "critical" : "normal",
                actions: n.actions.filter(function (a) { return a.identifier !== "default"; }).map(function (a) { return { id: a.identifier, text: a.text }; })
            }, root.noticeNow);
            // What has left the list can no longer be answered, and its sender is told so.
            var kept = root.box.kept.map(function (k) { return k.id; });
            server.trackedNotifications.values.slice().forEach(function (t) { if (kept.indexOf(t.id) < 0) t.expire(); });
    }
    PanelWindow {
        visible: noticePile.items.length > 0 || root.listOpen
        WlrLayershell.namespace: "artemis-notices"
        WlrLayershell.layer: WlrLayer.Overlay
        anchors { top: true; right: true }
        margins { right: 14; top: 10 }
        implicitWidth: noticePile.width
        implicitHeight: Math.max(1, noticePile.height)
        exclusionMode: ExclusionMode.Normal
        color: "transparent"
        Item {
            anchors.fill: parent
            HoverHandler { id: noticeHover } // a notice being read does not leave
            Notices {
                id: noticePile
                box: root.box
                now: root.noticeNow
                listing: root.listOpen
                icons: {
                    var out = {};
                    root.box.kept.forEach(function (n) { out[n.id] = n.icon; });
                    return out;
                }
                onAct: (id, action) => {
                    var n = root.live(id), a = n ? n.actions.find(function (x) { return x.identifier === action; }) : null;
                    if (a) a.invoke();
                    root.box = Announced.remove(root.box, id);
                }
                onDismiss: id => {
                    if (root.listOpen) { var n = root.live(id); if (n) n.dismiss(); root.box = Announced.remove(root.box, id); }
                    else root.box = Announced.dismiss(root.box, id);
                }
                onEmpty: { server.trackedNotifications.values.slice().forEach(function (n) { n.dismiss(); }); root.box = Announced.clear(root.box); }
                onQuiet: on => root.box = Announced.quiet(root.box, on)
            }
        }
    }

    // The level a key just changed, for a moment.
    function showLevel(what, share) { levelBar.what = what; levelBar.share = share; levelBar.shown = true; levelRest.restart(); }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var speaker: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    readonly property string loudness: speaker ? (speaker.muted ? "silent " : "sound ") + Math.round(100 * speaker.volume) : ""
    property string loudnessWas: ""
    // An output reports several figures while it settles, at sign-in or when it is plugged in.
    property bool heard: false
    onSpeakerChanged: { heard = false; hearing.restart(); }
    Timer { id: hearing; interval: 3000; running: true; onTriggered: root.heard = root.speaker !== null }
    onLoudnessChanged: {
        // The first figure is the state found, not a change somebody made.
        if (heard && loudness && loudnessWas && loudness !== loudnessWas) showLevel(speaker.muted ? "silent" : "sound", speaker.volume);
        if (loudness && !loudness.endsWith("NaN")) loudnessWas = loudness;
    }
    Timer { id: levelRest; interval: 1300; onTriggered: levelBar.shown = false }
    PanelWindow {
        visible: levelBar.shown || levelBar.opacity > 0
        WlrLayershell.namespace: "artemis-level"
        WlrLayershell.layer: WlrLayer.Overlay
        anchors { bottom: true }
        margins { bottom: root.railRoom + 176 } // above the desktop's row and its sentence
        implicitWidth: levelBar.width
        implicitHeight: levelBar.height
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        Level { id: levelBar }
    }

    // Administrator access: this shell answers for polkit in this session. While it asks, the panel
    // holds the keyboard and the desktop behind it is dimmed; Escape refuses.
    PolkitAgent { id: agent }
    PanelWindow {
        visible: agent.isActive
        WlrLayershell.namespace: "artemis-authority"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: agent.isActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: T.a(T.bg, 0.62)
        onVisibleChanged: if (visible) { root.startOpen = false; root.watchOpen = false; root.listOpen = false; authority.begin(); }
        Authority {
            id: authority
            anchors.centerIn: parent
            flow: agent.flow
            me: Quickshell.env("USER") || ""
            onCancel: if (agent.flow) agent.flow.cancelAuthenticationRequest()
        }
    }

    // Start, the panel the header's button opens (Start.qml). While it is open a surface under it
    // covers the desktop below the header, so a click anywhere else closes it; the panel itself is
    // on the overlay layer, above that surface, and holds the keyboard.
    PanelWindow {
        visible: root.startMapped
        WlrLayershell.namespace: "artemis-start-away"
        WlrLayershell.layer: WlrLayer.Top
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        color: Qt.rgba(0, 0, 0, 1 / 255)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.startOpen = false }
    }
    PanelWindow {
        visible: root.startMapped
        WlrLayershell.namespace: "artemis-start"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.startOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { top: true; left: true }
        margins { left: 14; top: 2 }
        implicitWidth: startPanel.fullW
        implicitHeight: startPanel.fullH
        exclusionMode: ExclusionMode.Normal
        color: "transparent"
        Start {
            id: startPanel
            anchors.fill: parent
            open: root.startOpen
            world: root.startWorld
            apps: root.localApps
            pinned: shortcuts.pinned
            reducedMotion: root.reducedMotion
            onOpenWatch: root.watchOpen = true
            onLaunch: id => glass.open(id)
            onTogglePin: id => shortcuts.toggle(id)
            onSessionRequest: action => glass.sessionAction(action)
            minute: root.minute
            onClose: root.startOpen = false
        }
    }

    // The rail: the windows, along the bottom of the screen (Rail.qml). Its surface spans the
    // screen so the rail keeps its middle as it grows, and takes the pointer only where the rail
    // is drawn; it stops short of the command card's corner at either end.
    PanelWindow {
        id: railWin
        WlrLayershell.namespace: "artemis-rail"
        WlrLayershell.layer: WlrLayer.Top
        anchors { bottom: true; left: true; right: true }
        implicitHeight: root.railRoom
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 42
        color: "transparent"
        mask: Region { item: rail }
        Rail {
            id: rail
            x: Math.round((parent.width - width) / 2)
            avail: parent.width - 620
            view: root.railView
            icons: root.railIcons
            pinned: shortcuts.pinned
            onLaunch: id => glass.open(id)
            active: root.active
            onOrder: function (code) { root.order(code); }
            onPressed: { previewOpen.stop(); root.railPreview = ""; }
            onPointedChanged: {
                if (pointed) {
                    previewFold.stop();
                    if (root.railPreview) root.railPreview = pointed; else previewOpen.restart();
                } else {
                    previewOpen.stop();
                    previewFold.restart();
                }
            }
        }
    }
    PanelWindow {
        visible: root.railPreview !== "" && root.previewInfo !== null
        WlrLayershell.namespace: "artemis-rail-preview"
        WlrLayershell.layer: WlrLayer.Top
        anchors { bottom: true; left: true }
        margins { left: root.previewX; bottom: root.railRoom }
        implicitWidth: preview.width
        implicitHeight: preview.height
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        Item {
            anchors.fill: parent
            HoverHandler {
                onHoveredChanged: root.overPreview = hovered
                onPointChanged: if (hovered) root.overPreview = true
            }
            RailPreview {
                id: preview
                info: root.previewInfo
                source: root.previewWindow
                size: root.previewClient ? root.previewClient.size : [16, 10]
                onAct: function (id) { root.order(Windows.lua[id](root.railPreview)); }
            }
        }
    }

    // The command card hides itself: touching the bottom edge under its corner reveals it until
    // the pointer has been off it for 0.6 s. Hidden, its surface is unmapped: it covers no window
    // and takes no clicks. Pinned (`pin true` over IPC; no control on screen yet) it stays shown.
    property bool cardPinned: false
    property bool cardShown: cardPinned
    property bool cardMapped: cardPinned
    function showCard() {
        cardMapped = true;
        cardShown = true;
        cardHide.restart(); // folds again if the pointer never moves onto the card
    }
    onCardPinnedChanged: if (cardPinned) showCard(); else cardShown = false
    onCardShownChanged: if (!cardShown) cardUnmap.restart()
    Timer { id: cardHide; interval: 600; onTriggered: if (!root.cardPinned && !cardHover.hovered) root.cardShown = false }
    Timer { id: cardUnmap; interval: 400; onTriggered: if (!root.cardShown) root.cardMapped = false }

    // The edge that reveals it: 288 x 16 at the bottom right, inside the 20 px gap under the windows.
    // It stays mapped under the card: hiding it while the pointer was on it left its hover state
    // stuck ("still inside"), so it never fired again. Any movement over it reveals the card.
    PanelWindow {
        visible: root.rehearsing // its commands are samples: they belong to the rehearsal
        WlrLayershell.namespace: "artemis-card-edge"
        WlrLayershell.layer: WlrLayer.Top
        anchors { bottom: true; right: true }
        implicitWidth: 288
        implicitHeight: 16
        exclusionMode: ExclusionMode.Ignore
        color: Qt.rgba(0, 0, 0, 1 / 255) // invisible, but a surface with content to take the pointer
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: root.showCard()
            onPositionChanged: root.showCard()
        }
    }

    PanelWindow {
        visible: root.cardMapped
        WlrLayershell.namespace: "artemis-card"
        WlrLayershell.layer: WlrLayer.Top
        anchors { bottom: true; right: true }
        implicitWidth: 288
        implicitHeight: 341
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        Item {
            anchors.fill: parent
            // Passive, so it sees the pointer over the card's own controls too. Any movement keeps
            // the card; leaving starts the fold, and the fold never hides it while hovered.
            HoverHandler {
                id: cardHover
                function keep() {
                    cardHide.stop();
                    root.cardShown = true;
                }
                onHoveredChanged: hovered ? keep() : cardHide.restart()
                onPointChanged: if (hovered) keep()
            }
            CommandCard { x: 8; y: 8; active: root.active && root.cardShown }
        }
    }
}
