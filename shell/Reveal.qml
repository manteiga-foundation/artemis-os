// One element's part in the assemble animation (the console's Arwes Animator): after its stagger
// delay it fades in and slides from (dx, dy); on exit it fades out. `flicker` is Arwes' flicker.
import QtQuick
import "Theme.js" as T

Item {
    id: r
    property bool active: false
    property int delay: 0
    property real dx: 0
    property real dy: 0
    property bool flicker: false
    property real p: 0 // 0 hidden, 1 shown
    readonly property bool shown: p >= 1

    opacity: flicker ? flick : p
    property real flick: 0
    transform: Translate { x: r.dx * (1 - r.p); y: r.dy * (1 - r.p) }

    onActiveChanged: {
        enter.stop();
        leave.stop();
        if (active) enter.start(); else leave.start();
    }
    Component.onCompleted: if (active) enter.start()

    SequentialAnimation {
        id: enter
        PauseAnimation { duration: r.delay }
        ParallelAnimation {
            NumberAnimation { target: r; property: "p"; to: 1; duration: T.enterMs; easing.type: Easing.OutSine }
            SequentialAnimation {
                // Arwes flicker: opacity steps 0, .5, .25, .75, .5, 1 over the enter duration.
                NumberAnimation { target: r; property: "flick"; to: 0.5; duration: T.enterMs / 5 }
                NumberAnimation { target: r; property: "flick"; to: 0.25; duration: T.enterMs / 5 }
                NumberAnimation { target: r; property: "flick"; to: 0.75; duration: T.enterMs / 5 }
                NumberAnimation { target: r; property: "flick"; to: 0.5; duration: T.enterMs / 5 }
                NumberAnimation { target: r; property: "flick"; to: 1; duration: T.enterMs / 5 }
            }
        }
    }
    ParallelAnimation {
        id: leave
        NumberAnimation { target: r; property: "p"; to: 0; duration: T.exitMs; easing.type: Easing.InSine }
        NumberAnimation { target: r; property: "flick"; to: 0; duration: T.exitMs }
    }
}
