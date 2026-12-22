// The core of the Glass: two shells of filament turning against each other round a white point, and
// two orbits. The conversation (Exchange.qml), the ring of open work (Work.qml) and the greeter show
// the same one. It keeps no clock of its own: whoever holds it steps `clock`, so nothing moves and
// no frame is drawn while they rest.
import QtQuick
import QtQuick.Shapes
import QtQuick3D
import QtQuick3D.Helpers
import "Theme.js" as T

Item {
    id: heart
    required property real clock
    required property real zoom
    property real radiusScale: 1
    property real wireAlpha: 0.6
    property color ink: T.player
    property color mint: T.views.browser.mist
    property bool stirred: false        // the inner shell breathes deeper while a reply is written
    property real light: 1              // the whole core, dimmed when it stands behind something

    // Build each filament once. Two counter-rotating shells fold around the
    // same axis; only their transforms and the light in transit change per tick.
    function threads(radius, count, twist) {
        var lines = [], stars = [];
        for (var j = 0; j < count; j++) {
            var a = 2 * Math.PI * j / count, prev;
            for (var i = 0; i <= 80; i++) {
                var u = Math.PI * i / 80;
                var t = a + twist * Math.cos(u) + 0.22 * Math.sin(4 * u + a * 3);
                var r = radius * (1 + 0.11 * Math.sin(5 * a + 6 * u) * Math.sin(u));
                var p = Qt.vector3d(r * Math.sin(u) * Math.cos(t), r * Math.cos(u), r * Math.sin(u) * Math.sin(t));
                if (i) lines.push(prev, p);
                if ((i + 17 * j) % 23 === 0 && i > 5 && i < 75) {
                    stars.push(p.minus(Qt.vector3d(1.6, 0, 0)), p.plus(Qt.vector3d(1.6, 0, 0)),
                               p.minus(Qt.vector3d(0, 1.6, 0)), p.plus(Qt.vector3d(0, 1.6, 0)));
                }
                prev = p;
            }
        }
        return [lines, stars];
    }
    function orbit(r, length = 180) {
        var out = [];
        for (var i = 0; i < length; i++) {
            var a = Math.PI * i / 90, b = Math.PI * (i + 1) / 90;
            out.push(Qt.vector3d(r * Math.cos(a), 0, r * Math.sin(a)), Qt.vector3d(r * Math.cos(b), 0, r * Math.sin(b)));
        }
        return out;
    }
    readonly property var outer: threads(104, 108, 1.9)
    readonly property var inner: threads(70, 64, -2.6)
    component Filament: Model {
        id: wire
        required property var points
        required property color ink
        geometry: ProceduralMesh { primitiveMode: ProceduralMesh.Lines; positions: wire.points }
        materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: wire.ink; alphaMode: PrincipledMaterial.Blend }
    }
    opacity: light
    Shape {
        anchors.centerIn: parent
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 195; centerY: 195; focalX: 195; focalY: 195; centerRadius: 195
                GradientStop { position: 0; color: T.a(T.arc, 0.72) }
                GradientStop { position: 0.18; color: T.a(T.ice, 0.32) }
                GradientStop { position: 0.56; color: T.a(T.ice, 0.10) }
                GradientStop { position: 1; color: "transparent" }
            }
            PathSvg { path: "M0,0 H390 V390 H0 Z" }
        }
        width: 390; height: 390; scale: 1.2 * heart.zoom
    }
    View3D {
        anchors.fill: parent
        camera: cam
        environment: ExtendedSceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent
            antialiasingMode: SceneEnvironment.MSAA; antialiasingQuality: SceneEnvironment.High
            glowEnabled: true; glowStrength: 0.95; glowBloom: 0.34; glowIntensity: 1.1; glowHDRMinimumValue: 0.44
        }
        OrthographicCamera { id: cam; z: 600; clipNear: 10; clipFar: 1200 }
        Node {
            readonly property real magnification: heart.zoom * heart.radiusScale
            scale: Qt.vector3d(magnification, magnification, magnification)
            Node {
                eulerRotation: Qt.vector3d(-24 + 12 * Math.sin(heart.clock * 0.42), heart.clock * 15, 27)
                Filament { points: heart.outer[0]; ink: T.a(T.ice, 0.58 * heart.wireAlpha) }
                Filament { points: heart.outer[1]; ink: T.neon }
            }
            Node {
                eulerRotation: Qt.vector3d(40, -heart.clock * 24, -32)
                readonly property real breath: 1 + (heart.stirred ? 0.13 : 0.055) * Math.sin(heart.clock * 4)
                scale: Qt.vector3d(breath, breath, breath)
                Filament { points: heart.inner[0]; ink: T.a(heart.ink, 0.73 * heart.wireAlpha) }
                Filament { points: heart.inner[1]; ink: T.neon }
            }
            Repeater3D {
                model: 2
                Node {
                    id: ring
                    required property int index
                    eulerRotation: Qt.vector3d(18 + index * 7, 0, index ? -26 : 22)
                    readonly property real radius: index ? 156 : 169
                    Filament { points: heart.orbit(ring.radius); ink: T.a(ring.index ? heart.mint : T.arc, 0.78) }
                    Node {
                        eulerRotation.y: heart.clock * (ring.index ? -50 : 39)
                        Filament {
                            points: heart.orbit(ring.radius, 21)
                            eulerRotation.y: ring.index ? 42 : 0
                            ink: T.neon
                        }
                        Model {
                            x: ring.radius; source: "#Sphere"; scale: Qt.vector3d(0.045, 0.045, 0.045)
                            materials: PrincipledMaterial { lighting: PrincipledMaterial.NoLighting; baseColor: T.neon }
                        }
                    }
                }
            }
        }
    }

    // The white point shines through the crossing strands rather than being
    // occluded by them. This is a small static gradient, not a full-scene blur.
    Shape {
        anchors.centerIn: parent; width: 100; height: 100; scale: heart.zoom
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 50; centerY: 50; focalX: 50; focalY: 50; centerRadius: 50
                GradientStop { position: 0; color: T.neon }
                GradientStop { position: 0.075; color: T.neon }
                GradientStop { position: 0.15; color: T.a(T.arc, 0.83) }
                GradientStop { position: 0.48; color: T.a(T.arc, 0.32) }
                GradientStop { position: 1; color: "transparent" }
            }
            PathSvg { path: "M0 0 H100 V100 H0 Z" }
        }
    }
}
