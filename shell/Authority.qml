// A program asks to act as administrator (polkit). The panel says who asks, for what and as whom,
// in that order, and takes the password on its own exclusive surface. The secret lives in the field
// until it is handed over and is cleared at once: it is never bound, reported or logged.
import QtQuick
import "Theme.js" as T

FocusScope {
    id: a
    property var flow: null             // Quickshell's AuthFlow
    property string me: ""              // the account of this session
    property bool answered: false       // changing account ends a session too; only an answer is refused
    property bool failed: flow !== null && answered && flow.failed
    readonly property int accounts: flow ? flow.identities.length : 0
    onFlowChanged: { secret.text = ""; answered = false; own(); }
    // polkit lists every administrator. The one at the keyboard is asked first.
    function own() {
        if (!flow) return;
        for (var i = 0; i < flow.identities.length; i++)
            if (!flow.identities[i].isGroup && flow.identities[i].string === me) { flow.selectedIdentity = flow.identities[i]; return; }
    }
    function other() {
        if (accounts < 2) return;
        secret.text = ""; answered = false;
        for (var i = 0; i < accounts; i++)
            if (flow.identities[i] === flow.selectedIdentity) { flow.selectedIdentity = flow.identities[(i + 1) % accounts]; break; }
        secret.forceActiveFocus();
    }
    signal cancel()
    width: 470
    height: 232 + (said.visible ? 24 : 0)
    focus: true
    function begin() { secret.text = ""; secret.forceActiveFocus(); }
    function give() {
        if (!flow || !flow.isResponseRequired) return;
        var value = secret.text;
        secret.text = "";
        answered = true;
        flow.submit(value);
    }
    Keys.onEscapePressed: { secret.text = ""; cancel(); }

    component Words: Text {
        renderType: Text.NativeRendering; textFormat: Text.PlainText
        font.family: T.font; font.pixelSize: 14; color: T.frost
    }
    component Small: Words { font.family: T.mono; font.pixelSize: 10; font.letterSpacing: 1; color: T.steel.sky; elide: Text.ElideRight }
    component Press: Item {
        id: b
        property string label
        property bool lead: false
        signal pressed()
        width: 122; height: 28
        Accessible.role: Accessible.Button; Accessible.name: label
        Accessible.onPressAction: pressed()
        Chamfer { anchors.fill: parent; fill: T.a(hit.containsMouse ? T.royal : T.base, hit.containsMouse ? 0.6 : b.lead ? 0.5 : 0.2); border: hit.containsMouse || b.lead ? T.mist : T.a(T.azure, 0.6) }
        Small { anchors.centerIn: parent; text: b.label; color: hit.containsMouse || b.lead ? T.white : T.mist }
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pressed() }
    }

    Frame { anchors.fill: parent; fill: T.bg2; line: T.a(T.alert, 0.85); br: 14 }
    Rectangle { x: 0; y: 0; width: 64; height: 2; color: T.alert }
    Icon { x: 24; y: 25; width: 24; height: 24; name: "lock"; color: T.alert }
    Text { x: 62; y: 20; text: "ADMINISTRATOR ACCESS"; renderType: Text.NativeRendering; font.family: T.font; font.pixelSize: 15; font.weight: 700; font.letterSpacing: 2.6; color: T.white }
    Small { x: 62; y: 43; width: a.width - 86; text: a.flow ? a.flow.actionId : "" }
    Words { id: message; x: 24; y: 72; width: a.width - 48; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: a.flow ? a.flow.message : "" }

    Item {
        id: field
        x: 24; y: 122; width: a.width - 48; height: 38
        Rectangle { anchors.fill: parent; color: T.a(T.base, 0.22); border.color: a.failed ? T.alert : secret.activeFocus ? T.mist : T.azure }
        Words { visible: secret.text === ""; x: 14; anchors.verticalCenter: parent.verticalCenter; text: a.flow && a.flow.selectedIdentity ? "Password for " + (a.flow.selectedIdentity.displayName || a.flow.selectedIdentity.string) : "Password"; color: T.a(T.sky, 0.85) }
        TextInput {
            id: secret
            x: 14; width: parent.width - 28; height: parent.height
            verticalAlignment: TextInput.AlignVCenter
            echoMode: a.flow && a.flow.responseVisible ? TextInput.Normal : TextInput.Password
            passwordCharacter: "\u25aa"; passwordMaskDelay: 0
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
            font.family: T.mono; font.pixelSize: 16; color: T.white; clip: true; focus: true
            enabled: a.flow !== null
            onAccepted: a.give()
            Keys.onTabPressed: a.other()
        }
    }
    Words { id: said; visible: a.failed || (a.flow !== null && a.flow.supplementaryMessage !== ""); x: 24; y: 166; width: a.width - 48; elide: Text.ElideRight; font.pixelSize: 13; color: T.alert; text: a.failed ? "That password was not accepted. Try again or cancel." : a.flow ? a.flow.supplementaryMessage : "" }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 24
        y: a.height - 48; spacing: 10
        Press { label: "CANCEL"; onPressed: { secret.text = ""; a.cancel(); } }
        Press { label: "ALLOW"; lead: true; onPressed: a.give() }
    }
    Press { visible: a.accounts > 1; x: 24; y: a.height - 48; label: "OTHER ACCOUNT"; onPressed: a.other() }
    Small { visible: a.accounts < 2; x: 24; y: a.height - 40; text: "ESC CANCELS"; font.pixelSize: 9; color: T.steel.azure }
}
