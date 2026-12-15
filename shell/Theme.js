.pragma library
// The console's Cosmos palette (ArtemisRev2 src/views.ts) and the colour mixes its CSS uses.
var bg = "#02061a";
var bg2 = "#040b26";
var deep = "#071441";
var navy = "#0b1f66";
var base = "#1034a6";
var royal = "#2a4fc4";
var azure = "#4c6fe0";
var sky = "#7b98f0";
var mist = "#a9bdf7";
var frost = "#d6e0fc";
var white = "#eef3ff";
var alert = "#e0b85c";
// Artemis herself (the console's `player`) and her marks (`trail`).
var player = "#9fb6ff";
var trail = "#ff8a00";
// Kept for a confirmed hostile presence, never for decoration.
var hostile = "#ff5a6a";

// The console's three view palettes (ArtemisRev2 src/views.ts), carried whole: Cosmos is the
// estate's blue (the names above), Browser is viridian, Page is orpiment amber.
var views = {
    cosmos: { deep: deep, navy: navy, base: base, royal: royal, azure: azure, sky: sky, mist: mist, frost: frost, white: white },
    browser: { deep: "#002410", navy: "#00381a", base: "#005d2c", royal: "#007743", azure: "#009561", sky: "#43b48a", mist: "#8fcfb3", frost: "#cce9db", white: "#eaf7f0" },
    page: { deep: "#2d1100", navy: "#481b00", base: "#954c00", royal: "#b16600", azure: "#c88000", sky: "#d8a239", mist: "#e3c085", frost: "#efdec4", white: "#f9f2e7" }
};
// Steel: a ramp without a hue, for small print and for what belongs to no view (this desktop's
// own, not the console's). Cinnabar: a red ramp in the same nine steps, this desktop's own too,
// for the offense tools (the maintainer's colour for them); deeper than the hostile red above.
// And a ramp for each group of Start's tools, so the estate's blue is one voice of four: defense
// the estate's blue, offense cinnabar, office viridian, the system steel.
var steel = { deep: "#12161f", navy: "#1c2230", base: "#394459", royal: "#56627a", azure: "#7a879f", sky: "#a5afc3", mist: "#c4cbd8", frost: "#dfe3eb", white: "#f3f5f9" };
var cinnabar = { deep: "#2d0509", navy: "#48080f", base: "#951824", royal: "#b12431", azure: "#c83644", sky: "#e0565f", mist: "#eb9aa0", frost: "#f5d0d3", white: "#fbeeef" };
var groups = { defense: views.cosmos, offense: cinnabar, office: views.browser, system: steel };
// A lit tube's core: the white neon of the Start band and the thin light along the shell's edges.
var neon = "#ffffff";
// Reflected light on the Glass, between Cosmos sky and the Browser's viridian.
var ice = "#61c6ff";
var arc = "#80eaff";

// The condition ladder's colours, lowest to highest (header.mjs LEVELS): the estate's blue, a
// brighter attention, the console's gold, a hot orange, the hostile red.
var levels = [sky, frost, alert, "#f2823a", hostile];
// How far the header's own lines lean toward the condition's colour at each level.
var lean = [0, 0, 0.5, 0.75, 0.9];

function rgb(hex) {
    if (typeof hex !== "string") return [hex.r, hex.g, hex.b]; // a QML colour
    var n = parseInt(hex.slice(1), 16);
    return [((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255];
}

// color-mix(in srgb, <hex> <pct>%, transparent) == the colour at that alpha.
function a(hex, alpha) {
    var c = rgb(hex);
    return Qt.rgba(c[0], c[1], c[2], alpha);
}

// color-mix(in srgb, <to> <k>, <from>) at an alpha.
function mix(from, to, k, alpha) {
    var f = rgb(from), t = rgb(to);
    return Qt.rgba(f[0] + (t[0] - f[0]) * k, f[1] + (t[1] - f[1]) * k, f[2] + (t[2] - f[2]) * k, alpha === undefined ? 1 : alpha);
}

var font = "Titillium Web";
var mono = "JetBrains Mono";

// Arwes timings the console sets (AnimatorGeneralProvider): enter 0.4 s, exit 0.3 s, stagger 0.06 s.
var enterMs = 400;
var exitMs = 300;
var staggerMs = 60;
