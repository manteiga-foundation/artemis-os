// An application's icon in the shell's own light at rest, in its true colours when lit; one without
// artwork gets the plain mark. The provider answers a missing name with a placeholder, so names are
// checked before they come here.
import QtQuick
import QtQuick.Effects
import "Theme.js" as T

Item {
    id: mark
    property string icon: ""
    property bool lit: false
    property color tone: T.mist
    property real size: 16
    property string fallback: "software"
    width: size; height: size
    Image {
        id: art
        anchors.fill: parent
        source: mark.icon ? "image://icon/" + mark.icon : ""
        sourceSize: Qt.size(96, 96)
        visible: false
    }
    MultiEffect {
        anchors.fill: art; source: art
        visible: art.status === Image.Ready
        colorization: mark.lit ? 0 : 0.8; colorizationColor: mark.tone
        brightness: mark.lit ? 0 : 0.18
    }
    Icon { anchors.fill: parent; visible: art.status !== Image.Ready; name: mark.fallback; color: mark.lit ? T.white : mark.tone }
}
