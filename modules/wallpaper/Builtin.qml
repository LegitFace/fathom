import QtQuick
import qs.config

// A built-in wallpaper: one fragment shader, coloured by the active preset.
// No image memory: drawn by the GPU when the background repaints.
ShaderEffect {
    id: fx
    property string name: "glow"
    readonly property var modes: ({ plain: 0, glow: 1, gradient: 2, contour: 3, grid: 4 })
    // Thumbnails render the same scene scaled down, so details keep their proportions.
    property real designWidth: width

    readonly property vector2d res: Qt.vector2d(width, height)
    // The live theme by default; preset previews pass their own colours.
    property color bg: Theme.bg
    property color fg: Theme.fg
    property color accent: Theme.accent
    property color accent2: Theme.accent2
    readonly property real mode: modes[name] ?? 1
    readonly property real grain: Config.wallpaper.grain
    readonly property real scale: width / designWidth
    readonly property bool ready: true
    fragmentShader: Qt.resolvedUrl("../../assets/shaders/wallpaper.frag.qsb")
}
