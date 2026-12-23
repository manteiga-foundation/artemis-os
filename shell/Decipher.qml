// Arwes' "decipher" text: while entering, the letters not yet revealed show random glyphs and
// resolve left to right. A new value while shown deciphers again (the condition changing).
import QtQuick
import "Theme.js" as T

Text {
    textFormat: Text.PlainText
    id: t
    property string value: ""
    property bool active: false
    property int delay: 0
    property real p: 0
    readonly property string glyphs: "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#%&*+=<>/"

    renderType: Text.NativeRendering
    text: {
        if (p >= 1) return value;
        var n = Math.floor(p * value.length), s = value.slice(0, n);
        for (var i = n; i < value.length; i++)
            s += value[i] === " " ? " " : glyphs[Math.floor(Math.random() * glyphs.length)];
        return s;
    }
    opacity: p > 0 ? 1 : 0

    onActiveChanged: {
        run.stop();
        again.stop();
        if (active) run.start(); else p = 0;
    }
    onValueChanged: if (active && p >= 1) again.restart()
    Component.onCompleted: if (active) run.start()
    SequentialAnimation {
        id: run
        PauseAnimation { duration: t.delay }
        NumberAnimation { target: t; property: "p"; from: 0.001; to: 1; duration: T.enterMs }
    }
    NumberAnimation { id: again; target: t; property: "p"; from: 0.001; to: 1; duration: T.enterMs }
}
