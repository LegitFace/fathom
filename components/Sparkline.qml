import QtQuick
import QtQuick.Shapes
import qs.config

// Redraws only when a new sample arrives.
Item {
    id: g
    property var values: []          // 0..1, newest last
    property int capacity: 60        // samples across the full width
    property color color: Theme.accent
    property real lineWidth: 1.4
    property bool fill: true
    property bool dot: true

    readonly property var pts: {
        const n = values.length, step = width / Math.max(1, capacity - 1);
        const out = [];
        for (let i = 0; i < n; i++)
            out.push([width - (n - 1 - i) * step, height - Math.max(0, Math.min(1, values[i])) * (height - lineWidth) - lineWidth / 2]);
        return out;
    }
    readonly property string line: pts.length > 1 ? "M " + pts.map(p => p[0].toFixed(1) + " " + p[1].toFixed(1)).join(" L ") : ""

    Shape {
        anchors.fill: parent
        visible: g.line !== ""
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: g.height
                GradientStop { position: 0; color: Theme.alpha(g.color, g.fill ? 0.28 : 0) }
                GradientStop { position: 1; color: Theme.alpha(g.color, 0) }
            }
            PathSvg { path: g.line ? g.line + ` L ${g.width} ${g.height} L ${g.pts[0][0]} ${g.height} Z` : "" }
        }
        ShapePath {
            strokeColor: g.color
            strokeWidth: g.lineWidth
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: g.line }
        }
    }
    Rectangle {
        visible: g.dot && g.pts.length > 0
        width: 4; height: 4
        x: (g.pts[g.pts.length - 1]?.[0] ?? 0) - 2
        y: (g.pts[g.pts.length - 1]?.[1] ?? 0) - 2
        color: g.color
    }
}
