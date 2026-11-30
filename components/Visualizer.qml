import QtQuick
import QtQuick.Shapes
import qs.config
import qs.services

// Audio visualizer. Styles: bars, mirror, line, wave, waveform, blocks.
Item {
    id: v
    property string style: Config.visualizer.style
    property int count: 32
    property color color: Theme.accent
    property color color2: Theme.accent2
    property real gap: Math.max(1, width / count * 0.28)
    property real lineWidth: 1.6
    // Rest level, so a quiet moment still shows a hairline instead of nothing.
    property real floor: 0.03

    property var shown: []

    Component.onCompleted: Spectrum.ref()
    Component.onDestruction: Spectrum.unref()

    // Resample to `count`, then fast attack / soft decay so motion reads as fluid.
    Connections {
        target: Spectrum
        function onLevelsChanged() {
            const src = Spectrum.levels, n = v.count, out = new Array(n);
            for (let i = 0; i < n; i++) {
                let x = 0;
                if (src.length) {
                    const a = Math.floor(i * src.length / n), b = Math.max(a + 1, Math.floor((i + 1) * src.length / n));
                    for (let j = a; j < b; j++) x = Math.max(x, src[j]);
                }
                const prev = v.shown[i] ?? 0;
                out[i] = Math.max(v.floor, x > prev ? x * 0.7 + prev * 0.3 : prev * 0.82 + x * 0.18);
            }
            v.shown = out;
        }
    }
    function at(i) { return shown[i] ?? floor; }

    readonly property bool barLike: style === "bars" || style === "mirror"
    readonly property real colW: (width - gap * (count - 1)) / count

    Repeater {
        model: v.barLike ? v.count : 0
        Rectangle {
            required property int index
            readonly property real h: Math.max(v.lineWidth, v.at(index) * v.height)
            x: index * (v.colW + v.gap)
            width: v.colW
            height: h
            y: v.style === "mirror" ? (v.height - h) / 2 : v.height - h
            radius: Math.min(width / 2, 2)
            gradient: Gradient {
                GradientStop { position: 0; color: v.color }
                GradientStop { position: 1; color: v.style === "mirror" ? v.color : Theme.alpha(v.color, 0.35) }
            }
        }
    }

    readonly property real cell: Math.max(2, Math.min(colW, height / 6))
    readonly property int rows: Math.max(1, Math.floor((height + gap) / (cell + gap)))
    Repeater {
        model: v.style === "blocks" ? v.count : 0
        Item {
            id: column
            required property int index
            readonly property int lit: Math.round(v.at(index) * v.rows)
            x: index * (v.colW + v.gap) + (v.colW - v.cell) / 2
            width: v.cell
            height: v.height
            Repeater {
                model: v.rows
                Rectangle {
                    required property int index
                    width: v.cell
                    height: v.cell
                    radius: Math.min(1.5, v.cell / 4)
                    y: v.height - (index + 1) * (v.cell + v.gap) + v.gap
                    color: index === column.lit - 1 && column.lit > 1 ? v.color2 : v.color
                    opacity: index < column.lit ? 1 : 0.1
                }
            }
        }
    }

    function points(mirror) {
        const n = count, pts = [];
        for (let i = 0; i < n; i++) {
            const x = n === 1 ? width / 2 : i * width / (n - 1);
            const a = at(i) * (mirror ? height / 2 : height);
            pts.push([x, mirror ? height / 2 - a : height - a]);
        }
        return pts;
    }
    // Catmull-Rom through the points, as cubic segments.
    function curve(pts, move) {
        let d = move ? `M ${pts[0][0]} ${pts[0][1]}` : "";
        for (let i = 0; i < pts.length - 1; i++) {
            const p0 = pts[Math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(pts.length - 1, i + 2)];
            d += ` C ${p1[0] + (p2[0] - p0[0]) / 6} ${p1[1] + (p2[1] - p0[1]) / 6} ${p2[0] - (p3[0] - p1[0]) / 6} ${p2[1] - (p3[1] - p1[1]) / 6} ${p2[0]} ${p2[1]}`;
        }
        return d;
    }
    readonly property string path: {
        if (barLike || style === "blocks" || width <= 0) return "";
        const s = shown;    // dependency
        if (style === "line") {
            const pts = points(false);
            return "M " + pts.map(p => p[0] + " " + p[1]).join(" L ");
        }
        if (style === "wave") {
            const pts = points(false);
            return curve(pts, true);
        }
        const top = points(true);
        const bottom = top.map(p => [p[0], height - p[1]]).reverse();
        return curve(top, true) + ` L ${bottom[0][0]} ${bottom[0][1]}` + curve(bottom, false) + " Z";
    }

    Shape {
        anchors.fill: parent
        visible: v.path !== ""
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: v.height
                GradientStop { position: 0; color: Theme.alpha(v.color, v.style === "waveform" ? 0.7 : 0.32) }
                GradientStop { position: v.style === "waveform" ? 0.5 : 1; color: Theme.alpha(v.color, v.style === "waveform" ? 0.28 : 0.0) }
                GradientStop { position: 1; color: Theme.alpha(v.color, v.style === "waveform" ? 0.7 : 0.0) }
            }
            PathSvg { path: v.style === "wave" ? v.path + ` L ${v.width} ${v.height} L 0 ${v.height} Z` : v.style === "waveform" ? v.path : "" }
        }
        ShapePath {
            strokeColor: v.color
            strokeWidth: v.lineWidth
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathSvg { path: v.style === "waveform" ? "" : v.path }
        }
    }
}
