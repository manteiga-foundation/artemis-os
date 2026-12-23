// The command card (CommandCard.tsx + styles.css .command-card), 266 x 319: the Arwes Kranox frame
// (its paths copied at this size from the console's DOM), title, the 3 x 3 grid, the hint line,
// and the illuminator (a soft light following the pointer).
import QtQuick
import QtQuick.Shapes
import "Theme.js" as T

Reveal {
    id: card
    width: 266
    height: 319
    dx: 18
    property var hovered: null

    readonly property var commands: [
        { key: "A", name: "Target", hint: "Arm targeting, then select a node to lock on and zoom." },
        { key: "S", name: "Stop", hint: "Halt or resume the force simulation." },
        { key: "D", name: "Autopilot", hint: "Fly the site on its own, branch by branch. Each press steps the speed: slow, regular, max, off.", pips: true },
        { key: "V", name: "View", hint: "Return to the Browser view: live page." },
        { key: "F", name: "Focus", hint: "Zoom to the selection; with nothing selected, tour the sectors, then fit the whole network." },
        { key: "I", name: "Interceptor", hint: "Open the Interceptor: every request and response, with the proxy to hold, edit, forward and drop." },
        { key: "P", name: "Artemis", hint: "Talk to Artemis, your agent: ask her about the application while she reads the cosmos in amber. P again stands her down." },
        { key: "R", name: "Regenerate", hint: "Generate a new network topology." },
        { key: "X", name: "Clear", hint: "Clear selection, holds and targeting." }
    ]

    // Frame: bg fill (deep 78%) and the two corner lines (azure 1.5 px, 3 px glow).
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: card.p
        ShapePath {
            strokeWidth: -1
            fillColor: T.a(T.deep, 0.78)
            PathSvg { path: "M 20,316 L 10,306 L 10,79 L 0,69 L 0,33 L 10,23 L 10,11.5 L 18.5,3 L 246,3 L 256,13 L 256,240 L 266,250 L 266,286 L 256,296 L 256,307.5 L 247.5,316 Z" }
        }
    }
    Glow {
        anchors.fill: parent
        glow: T.a(T.azure, 0.6); blur: 0.3; blurMax: 12; pad: 6
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: T.azure; strokeWidth: 1.5; fillColor: "transparent"
                strokeStyle: ShapePath.DashLine; dashPattern: [40, 40]; dashOffset: 40 * (1 - card.p)
                PathSvg { path: "M 7.75,20.75 L 7.75,10.75 L 17.75,0.75 L 53.75,0.75" }
            }
            ShapePath {
                strokeColor: T.azure; strokeWidth: 1.5; fillColor: "transparent"
                strokeStyle: ShapePath.DashLine; dashPattern: [40, 40]; dashOffset: 40 * (1 - card.p)
                PathSvg { path: "M 258.25,298.25 L 258.25,308.25 L 248.25,318.25 L 212.25,318.25" }
            }
        }
    }

    // Illuminator: a 260 px radial light, azure at 11%, under the pointer.
    Item {
        anchors.fill: parent
        clip: true
        Shape {
            id: light
            width: 260; height: 260
            visible: pointer.containsMouse
            x: pointer.mouseX - 130; y: pointer.mouseY - 130
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: 130; centerY: 130; centerRadius: 130; focalX: 130; focalY: 130
                    GradientStop { position: 0; color: T.a(T.azure, 0.11) }
                    GradientStop { position: 1; color: T.a(T.azure, 0) }
                }
                PathSvg { path: "M0 130 A130 130 0 1 0 260 130 A130 130 0 1 0 0 130 Z" }
            }
        }
    }
    MouseArea { id: pointer; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }

    // Title: COMMAND ... COSMOS, or the hovered command's name and key
    Text {
        textFormat: Text.PlainText
        x: 16; y: 12
        text: "COMMAND"
        renderType: Text.NativeRendering
        font.family: T.font; font.pixelSize: 12; font.weight: 600; font.letterSpacing: 3.12
        color: T.mist
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 16
        y: 15
        spacing: 4
        Text {
            textFormat: Text.PlainText
            text: card.hovered ? card.hovered.name.toUpperCase() : "CYBER DEFENSE"
            renderType: Text.NativeRendering
            font.family: T.mono; font.pixelSize: 11; font.weight: 500; font.letterSpacing: 0.66
            color: T.sky
        }
        Rectangle {
            visible: card.hovered !== null
            width: kbd.implicitWidth + 10; height: 15
            color: "transparent"
            border.width: 1; border.color: T.a(T.sky, 0.5)
            Text { textFormat: Text.PlainText; id: kbd; anchors.centerIn: parent; text: card.hovered ? card.hovered.key : ""; renderType: Text.NativeRendering; font.family: T.mono; font.pixelSize: 10; color: T.white }
        }
    }

    Grid {
        x: 20; y: 39
        columns: 3
        spacing: 8
        Repeater {
            model: card.commands
            CmdButton {
                key: modelData.key
                name: modelData.name
                hint: modelData.hint
                pips: !!modelData.pips
                active: card.active
                delay: 100 + index * 35
                onHover: (cmd) => card.hovered = cmd
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        x: 16; y: 275
        width: 234
        wrapMode: Text.WordWrap
        lineHeight: 15.6; lineHeightMode: Text.FixedHeight
        text: card.hovered ? card.hovered.hint : "Hover a command or press its hotkey."
        renderType: Text.NativeRendering
        font.family: T.font; font.pixelSize: 12; font.weight: 400
        color: T.sky
    }
}
