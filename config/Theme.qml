pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var a: Config.appearance

    // Colour presets. Each pairs a near-black ground tinted toward its hue with two accents that
    // sit well together (complementary or warm/cool), plus darker accents and a paper ground for light mode.
    readonly property var presets: ({
        signal:  { name: "Signal",  bg: "#050506", accent: "#ff5a2a", accent2: "#3dff9a", lbg: "#f3f3f0", laccent: "#d9461b", laccent2: "#0c9a5d" },
        abyss:   { name: "Abyss",   bg: "#020405", accent: "#3dff9a", accent2: "#ff3b3b", lbg: "#eef3f0", laccent: "#0c9a5d", laccent2: "#cf2a2a" },
        ember:   { name: "Ember",   bg: "#0a0605", accent: "#ff5a2a", accent2: "#ffc533", lbg: "#f6f1ea", laccent: "#d9461b", laccent2: "#a87a05" },
        tide:    { name: "Tide",    bg: "#03070b", accent: "#4cc9f0", accent2: "#f4a261", lbg: "#eef3f6", laccent: "#0a7fae", laccent2: "#bf6420" },
        violet:  { name: "Violet",  bg: "#07060b", accent: "#b58fff", accent2: "#7fe0c4", lbg: "#f3f1f8", laccent: "#7448e0", laccent2: "#1b9479" },
        moss:    { name: "Moss",    bg: "#060805", accent: "#b5e655", accent2: "#e9c46a", lbg: "#f2f3ec", laccent: "#5b8a10", laccent2: "#a2741a" },
        rose:    { name: "Rose",    bg: "#0b0608", accent: "#ff6b9a", accent2: "#ffd166", lbg: "#f8f1f3", laccent: "#d23067", laccent2: "#a87a05" },
        dune:    { name: "Dune",    bg: "#0b0907", accent: "#e9a46a", accent2: "#8fb8a8", lbg: "#f4efe7", laccent: "#b5652a", laccent2: "#467666" },
        glacier: { name: "Glacier", bg: "#05070a", accent: "#8ab4ff", accent2: "#ffd6a5", lbg: "#f0f3f8", laccent: "#2f66d6", laccent2: "#b2762a" },
        mono:    { name: "Mono",    bg: "#050506", accent: "#f3f3f0", accent2: "#8b8b94", lbg: "#f3f3f0", laccent: "#0c0c0f", laccent2: "#5e5e66" }
    })
    readonly property var presetOrder: ["signal", "abyss", "ember", "tide", "violet", "moss", "rose", "dune", "glacier", "mono"]
    readonly property var neutrals: ({
        dark:  { fg: "#f3f3f0", mute: "#8b8b94", dim: "#55555d", danger: "#ff2a2a" },
        // Light greys are darker than a mirror of dark mode: small mono labels on a pale ground
        // need ~4.5:1 to stay readable (dim ≈ 4.6:1, mute ≈ 7.6:1 on the paper grounds).
        light: { fg: "#0c0c0f", mute: "#4a4a52", dim: "#6e6e78", danger: "#c81818" }
    })

    property int hour: new Date().getHours()
    readonly property bool light: a.mode === "light"
        || (a.mode === "auto" && hour >= a.lightFrom && hour < a.darkFrom)
    readonly property var n: neutrals[light ? "light" : "dark"]
    // "wallpaper" is the palette picked from the image wallpaper (WallColors), when there is one.
    readonly property var p: a.palette === "wallpaper" && WallColors.preset ? WallColors.preset : presets[a.palette] || presets.signal

    readonly property color bg: parse(a.background) || (light ? p.lbg : p.bg)
    readonly property color bg2: Qt.tint(bg, alpha(fg, 0.035))
    readonly property color bg3: Qt.tint(bg, alpha(fg, 0.07))
    readonly property color fg: parse(a.foreground) || n.fg
    readonly property color mute: n.mute
    readonly property color dim: n.dim
    readonly property color line: alpha(fg, a.borders ? 0.09 : 0)
    readonly property color line2: alpha(fg, a.borders ? 0.18 : 0.06)
    readonly property color accent: parse(a.accent) || (light ? p.laccent : p.accent)
    readonly property color accent2: parse(a.accent2) || (light ? p.laccent2 : p.accent2)
    readonly property color danger: n.danger
    readonly property color onAccent: (0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b) > 0.45 ? "#050506" : "#ffffff"

    // Light mode: panels are near-white cards above the paper ground, not a greyer tint of it.
    readonly property color panel: alpha(light ? Qt.tint(bg, Qt.rgba(1, 1, 1, 0.75)) : bg2, a.panelOpacity)
    readonly property color barBg: alpha(bg, a.barOpacity)
    readonly property color hover: alpha(fg, 0.06)

    readonly property string sans: a.fontSans
    readonly property string mono: a.fontMono
    readonly property string pixel: a.fontPixel
    readonly property string icons: "lucide"
    // User colours are CSS/niri style #rrggbb[aa]; QML would read 8 digits as #aarrggbb.
    function parse(str) {
        if (typeof str !== "string" || !str) return str;
        return str.length === 9 ? Qt.color("#" + str.slice(7) + str.slice(1, 7)) : Qt.color(str);
    }
    function alpha(c, o) { return Qt.rgba(c.r, c.g, c.b, o); }
    function fs(px) { return Math.round(px * a.fontScale); }

    readonly property int radius: a.radius
    readonly property int radiusSmall: Math.max(0, Math.round(a.radius * 0.6))

    // cubic-bezier(.2,.7,.1,1) as a Qt bezier curve: the default for state changes.
    readonly property var ease: [0.2, 0.7, 0.1, 1, 1, 1]
    readonly property var easeInOut: [0.65, 0, 0.35, 1, 1, 1]
    // Things arriving decelerate hard (long soft landing); things leaving accelerate away.
    readonly property var enter: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var exit: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property bool motion: !a.reducedMotion && !Config.general.lowResource
    readonly property real speed: motion ? 1 / Math.max(0.1, a.animationSpeed) : 0
    readonly property int fast: 160 * speed
    readonly property int med: 300 * speed
    readonly property int slow: 500 * speed
    readonly property int reveal: 170 * speed      // one part fading in while a panel builds
    readonly property int stagger: 14 * speed      // delay between parts
    readonly property int unroll: 190 * speed      // panel surface unrolling from its edge
    readonly property bool blur: a.blur && !Config.general.lowResource
    readonly property bool shadows: a.shadows && !Config.general.lowResource

    // Only ticks while auto mode is on.
    Timer {
        running: root.a.mode === "auto"
        interval: 60000
        repeat: true
        onTriggered: root.hour = new Date().getHours()
    }
}
