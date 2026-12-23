//@ pragma NativeTextRendering
// The lock (Super+L, Start's Lock, before sleep): the greeter's picture with the hour over it. It is
// a process of its own, so the desktop's shell can fall or restart behind it, and the compositor
// keeps the session locked whatever happens to this one; artemis-lock (nixos/arrival.nix) then hands
// over to Hyprlock. Only PAM opens it. There is no call, signal or key that does, and it names no
// window, file or notice.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import "Theme.js" as T

ShellRoot {
    id: root
    FontLoader { source: "fonts/titillium-web-latin-300-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-400-normal.woff" }
    FontLoader { source: "fonts/titillium-web-latin-600-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-400-normal.woff" }
    FontLoader { source: "fonts/jetbrains-mono-latin-500-normal.woff" }

    // artemis-lock takes this status, and no other, for a session that was opened.
    readonly property int opened: 7
    property string phase: "asking"     // asking, checking, refused, open
    property string pending: ""         // the password, held only between Enter and PAM's question
    property int attempts: 0
    property real now: Date.now()
    property real clock: 0
    property int moving: 400            // steps left: the core turns for a while, then holds still
    function stir() { moving = 400; }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.now = Date.now() }
    Timer { interval: 33; repeat: true; running: root.moving > 0; onTriggered: { root.moving--; root.clock += 0.02; } }

    function submit(secret) {
        if (!secret || phase === "checking" || phase === "open") return;
        phase = "checking";
        pending = secret;
        if (!pam.start()) { pending = ""; phase = "refused"; }
    }
    PamContext {
        id: pam
        config: "artemis-lock"
        onPamMessage: if (responseRequired) { var value = root.pending; root.pending = ""; respond(value); }
        onCompleted: result => {
            root.pending = "";
            if (result === PamResult.Success) { root.phase = "open"; lock.locked = false; leave.start(); }
            else { root.attempts++; root.phase = "refused"; root.stir(); }
        }
    }
    Timer { id: leave; interval: 200; onTriggered: Qt.exit(root.opened) }
    Process { id: ready; command: ["touch", Quickshell.env("ARTEMIS_LOCK_READY") || "/dev/null"] }

    WlSessionLock {
        id: lock
        locked: true
        onSecureStateChanged: if (secure) ready.running = true
        WlSessionLockSurface {
            id: surface
            color: T.bg
            MouseArea { anchors.fill: parent; cursorShape: Qt.BlankCursor; hoverEnabled: true; acceptedButtons: Qt.NoButton }
            Item {
                id: g
                anchors.fill: parent
                // The desktop's and the greeter's arithmetic: the core does not move between the three.
                readonly property real headroom: 46
                readonly property real footroom: 48
                readonly property real room: height - headroom - footroom - 164
                readonly property real k: Math.max(0.5, Math.min(2.3, width / 980, room / 430))
                readonly property real u: Math.max(0.8, Math.min(1.1, height / 900))
                component Words: Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    renderType: Text.CurveRendering; textFormat: Text.PlainText
                    font.family: T.font; font.pixelSize: Math.round(14 * g.u); color: T.mist
                    horizontalAlignment: Text.AlignHCenter
                }
                Heart {
                    y: g.headroom + Math.max(0, g.room - 430 * g.k) / 2
                    width: g.width; height: 2 * (213 * g.k + 4)
                    clock: root.clock; zoom: g.k; radiusScale: 0.82; wireAlpha: 0.5
                    light: root.phase === "open" ? 0.9 : root.phase === "checking" ? 0.7 : 0.45
                    ink: root.phase === "refused" ? T.steel.sky : T.player
                }
                Words { y: 14 * g.u; text: new Date(root.now).toISOString().slice(11, 16); font.pixelSize: Math.round(66 * g.u); font.weight: 300; color: T.white }
                Words {
                    y: 98 * g.u
                    text: Qt.formatDateTime(new Date(root.now), "dd MMM").toUpperCase() + "  //  UTC  //  " + Qt.formatDateTime(new Date(root.now), "HH:mm") + " HERE"
                    font.family: T.mono; font.pixelSize: Math.round(11 * g.u); font.letterSpacing: 1.6 * g.u; color: T.player
                }
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: g.height - 198 * g.u
                    width: 336 * g.u; height: 36 * g.u
                    Rectangle { anchors.fill: parent; color: T.a(T.bg, 0.74); border.width: 1; border.color: root.phase === "refused" ? T.alert : T.frost }
                    Rectangle { width: 2; height: parent.height; color: T.neon }
                    Words { visible: secret.text === ""; text: Quickshell.env("USER") || "Password"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Math.round(15 * g.u) }
                    TextInput {
                        id: secret
                        x: 16 * g.u; width: parent.width - 32 * g.u; height: parent.height
                        verticalAlignment: TextInput.AlignVCenter; horizontalAlignment: TextInput.AlignHCenter; clip: true
                        font.family: T.mono; font.pixelSize: Math.round(16 * g.u); color: T.white
                        echoMode: TextInput.Password; passwordCharacter: "\u25aa"; passwordMaskDelay: 0
                        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        focus: true
                        enabled: root.phase !== "checking" && root.phase !== "open"
                        onEnabledChanged: if (enabled) forceActiveFocus()
                        onTextChanged: root.stir()
                        Keys.onEscapePressed: text = ""
                        onAccepted: { var value = text; text = ""; root.submit(value); }
                        Component.onCompleted: forceActiveFocus()
                    }
                }
                Words {
                    y: g.height - 154 * g.u
                    text: root.phase === "refused" ? "Not recognised. Attempt " + root.attempts : root.phase === "checking" ? "Checking" : "Locked. Enter opens"
                    color: root.phase === "refused" ? T.alert : T.a(T.mist, 0.85)
                }
            }
        }
    }
}
