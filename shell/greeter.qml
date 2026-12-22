//@ pragma NativeTextRendering
// The greeter: the Glass before anyone is on watch. The same bezel stands where the desktop's will,
// the same core burns low in the middle, and signing in raises it, so arrival is one picture and not
// two programs. It talks to greetd and nothing else; the only thing it keeps is the last name used.
// Started by nixos/arrival.nix, which falls back to a text greeter when this one does not draw.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import "Theme.js" as T

ShellRoot {
    id: root
    FontLoader { source: "fonts/titillium-web-latin-300-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-400-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-600-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-700-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-400-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-500-normal.woff" }

    readonly property string memory: "/var/cache/artemis-greeter/last"
    // Only the picture, without a word or a field: scripts/lock-still.sh takes the lock's background.
    readonly property bool still: Quickshell.env("ARTEMIS_GREETER_STILL") === "1"
    readonly property string readyFile: Quickshell.env("ARTEMIS_GREETER_READY") || ""
    property string phase: "asking"     // asking, checking, refused, open
    property string said: ""
    property string pending: ""         // the password, held only between Enter and greetd's question
    property string armed: ""           // RESTART and SHUT DOWN are pressed twice

    FileView { id: last; path: root.memory; blockLoading: true; printErrors: false }
    FileView { id: accounts; path: "/etc/passwd"; blockLoading: true; printErrors: false }
    // The people of this machine: ordinary accounts that may open a shell.
    readonly property var people: accounts.text().split("\n").map(function (l) { return l.split(":"); })
        .filter(function (f) { return f.length > 6 && Number(f[2]) >= 1000 && Number(f[2]) < 60000 && !/(nologin|false)$/.test(f[6]); })
        .map(function (f) { return f[0]; })
    readonly property string remembered: {
        var name = last.text().trim();
        return people.indexOf(name) >= 0 ? name : people.length === 1 ? people[0] : "";
    }

    function submit(name, secret) {
        if (!name || phase === "checking" || phase === "open") return;
        said = "";
        phase = "checking";
        pending = secret;
        Greetd.createSession(name);
    }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) { var value = root.pending; root.pending = ""; Greetd.respond(value); }
            else if (error) root.said = message;
        }
        function onAuthFailure(message) { root.pending = ""; root.phase = "refused"; root.said = "Not recognised. Check the name and the password."; }
        function onError(error) { root.pending = ""; root.phase = "refused"; root.said = "Sign-in is not available: " + error; }
        function onReadyToLaunch() { root.pending = ""; root.phase = "open"; keep.running = true; leave.start(); }
    }
    Process { id: keep; command: ["sh", "-c", "printf %s \"$1\" > \"$2\"; : > \"$HOME/started\"", "keep", Greetd.user, root.memory] }
    Timer { id: leave; interval: 900; onTriggered: Greetd.launch(["artemis-session"], [], true) }
    Process { id: act }
    Timer { id: disarm; interval: 3500; onTriggered: root.armed = "" }
    function press(id) {
        if (armed !== id) { armed = id; disarm.restart(); return; }
        act.command = ["systemctl", id === "restart" ? "reboot" : "poweroff"];
        act.running = true;
    }

    PanelWindow {
        id: win
        WlrLayershell.namespace: "artemis-greeter"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: T.bg

        Item {
            id: g
            anchors.fill: parent
            // The Glass's own arithmetic (Glass.qml), so the bezel does not move at sign-in.
            readonly property real headroom: 46
            readonly property real footroom: 48
            readonly property real k: Math.max(0.2, Math.min((width - 32) / 1251, (height - headroom - footroom - 32) / 617))
            readonly property real f: Math.max(1, Math.min(1.32, (height - headroom - footroom - 32) / (617 * k)))
            readonly property real ox: width / 2 - 671.5 * k
            readonly property real oy: headroom + (height - headroom - footroom) / 2 - 378.5 * k
            function tallY(y) { return 378 + (y - 378) * f; }

            property real clock: 0
            property int frames: 0
            FrameAnimation {
                running: true
                onTriggered: {
                    g.clock += Math.min(0.05, frameTime) * (root.phase === "open" ? 3.2 : root.phase === "checking" ? 1.8 : 0.6);
                    // Drawn, not merely started: only now may the text greeter stand down.
                    if (++g.frames === 4 && root.readyFile) ready.running = true;
                }
            }
            Process { id: ready; command: ["touch", root.readyFile] }

            property real glow: root.phase === "open" ? 1 : root.phase === "checking" ? 0.8 : root.phase === "refused" ? 0.42 : 0.55
            Behavior on glow { NumberAnimation { duration: 520; easing.type: Easing.OutCubic } }
            Item {
                id: stage
                x: g.ox; y: g.oy; width: 1344; height: 756
                transform: Scale { xScale: g.k; yScale: g.k }
                opacity: 0.45 + 0.55 * g.glow
                Bezel { f: g.f }
            }
            Heart {
                x: g.ox + 356 * g.k; y: g.oy + (g.tallY(142) - 34) * g.k
                width: 632 * g.k; height: 472 * g.f * g.k
                clock: g.clock; zoom: g.k; wireAlpha: 0.55
                light: g.glow
                ink: root.phase === "refused" ? T.steel.sky : T.player
            }

            component Words: Text {
                renderType: Text.CurveRendering; textFormat: Text.PlainText
                font.family: T.font; font.pixelSize: Math.round(14 * g.k); color: T.mist
                horizontalAlignment: Text.AlignHCenter
            }
            component Small: Words { font.family: T.mono; font.pixelSize: Math.round(11 * g.k); font.letterSpacing: 1.6 * g.k }

            Column {
                visible: !root.still
                anchors.horizontalCenter: parent.horizontalCenter
                y: g.oy + (g.tallY(142) + 6) * g.k
                spacing: 5 * g.k
                Small { anchors.horizontalCenter: parent.horizontalCenter; text: "ARTEMIS OS  //  " + Qt.formatDateTime(new Date(g.minuteTick), "dd MMM").toUpperCase() + "  //  " + g.utc + " UTC"; color: T.player }
                Words {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.phase === "open" ? "The watch is yours." : "Who takes the watch?"
                    font.pixelSize: Math.round(20 * g.k); font.weight: 600; color: T.white
                }
            }
            property real minuteTick: Date.now()
            readonly property string utc: new Date(minuteTick).toISOString().slice(11, 16)
            Timer { interval: 1000; repeat: true; running: true; onTriggered: g.minuteTick = Date.now() }

            // Name and password. The name is filled in when it is known; Tab moves between the two.
            Item {
                id: form
                visible: !root.still
                anchors.horizontalCenter: parent.horizontalCenter
                y: g.oy + (g.tallY(614) - 128) * g.k
                width: 336 * g.k; height: 112 * g.k
                opacity: root.phase === "open" ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 260 } }
                component Field: Item {
                    id: fld
                    property alias text: input.text
                    property alias input: input
                    property bool secret: false
                    property string label
                    width: form.width; height: 36 * g.k
                    Rectangle { anchors.fill: parent; color: T.a(T.bg, 0.74); border.width: 1; border.color: root.phase === "refused" && fld.secret ? T.alert : input.activeFocus ? T.frost : T.a(T.azure, 0.75) }
                    Rectangle { visible: input.activeFocus; width: 2; height: parent.height; color: T.neon }
                    Words { visible: input.text === ""; x: 16 * g.k; anchors.verticalCenter: parent.verticalCenter; text: fld.label; color: T.a(T.sky, 0.9) }
                    TextInput {
                        id: input
                        x: 16 * g.k; width: parent.width - 32 * g.k; height: parent.height
                        verticalAlignment: TextInput.AlignVCenter; clip: true
                        font.family: fld.secret ? T.mono : T.font; font.pixelSize: Math.round(16 * g.k); font.weight: 600; color: T.white
                        selectionColor: T.royal
                        echoMode: fld.secret ? TextInput.Password : TextInput.Normal
                        passwordCharacter: "\u25aa"; passwordMaskDelay: 0
                        inputMethodHints: Qt.ImhNoAutoUppercase | (fld.secret ? Qt.ImhSensitiveData : 0)
                        enabled: root.phase !== "checking" && root.phase !== "open"
                        Keys.onEscapePressed: { text = ""; root.armed = ""; }
                    }
                }
                Field {
                    id: name
                    label: "Name"; text: root.remembered
                    input.KeyNavigation.tab: pass.input
                    input.onAccepted: pass.input.forceActiveFocus()
                }
                Field {
                    id: pass
                    y: 42 * g.k; secret: true; label: "Password"
                    input.KeyNavigation.tab: name.input
                    input.onAccepted: { var value = text; text = ""; root.submit(name.text.trim(), value); }
                }
                Words {
                    y: 85 * g.k; width: parent.width; elide: Text.ElideRight
                    text: root.said || (root.phase === "checking" ? "Checking" : "Enter signs in")
                    color: root.phase === "refused" ? T.alert : T.a(T.mist, 0.85)
                }
                Component.onCompleted: (name.text ? pass : name).input.forceActiveFocus()
                Connections { target: root; function onPhaseChanged() { if (root.phase === "refused") Qt.callLater(function () { pass.input.forceActiveFocus(); }); } }
            }

            Row {
                visible: !root.still
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - 34
                spacing: 26
                Repeater {
                    model: [["restart", "RESTART"], ["shutdown", "SHUT DOWN"]]
                    Row {
                        id: exit
                        required property var modelData
                        readonly property bool armed: root.armed === modelData[0]
                        spacing: 7
                        Icon { name: exit.modelData[0]; width: 12; height: 12; anchors.verticalCenter: parent.verticalCenter; color: exit.armed ? T.alert : hit.containsMouse ? T.white : T.steel.sky }
                        Text {
                            text: exit.armed ? "PRESS AGAIN" : exit.modelData[1]
                            font.family: T.mono; font.pixelSize: 10; font.letterSpacing: 1.4
                            color: exit.armed ? T.alert : hit.containsMouse ? T.white : T.steel.sky
                            MouseArea { id: hit; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.press(exit.modelData[0]) }
                        }
                    }
                }
            }
        }
    }
}
