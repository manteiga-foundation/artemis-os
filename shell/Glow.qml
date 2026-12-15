// Draws its children with a soft glow around them (CSS filter: drop-shadow(0 0 r colour)). A live
// layer on a visible item: a separate MultiEffect over a hidden source stops updating when only the
// source changes (the clock froze that way), so the effect is this item's own layer.
import QtQuick
import QtQuick.Effects

Item {
    id: g
    property color glow: "white"
    property real strength: 1
    property real blur: 0.6
    property int blurMax: 16
    property int pad: 10
    default property alias content: inner.data

    Item {
        x: -g.pad; y: -g.pad
        width: g.width + 2 * g.pad
        height: g.height + 2 * g.pad
        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            shadowEnabled: true
            shadowColor: g.glow
            shadowOpacity: g.strength
            shadowBlur: g.blur
            blurMax: g.blurMax
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }
        Item { id: inner; x: g.pad; y: g.pad; width: g.width; height: g.height }
    }
}
