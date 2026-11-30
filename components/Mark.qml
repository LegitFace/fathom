import QtQuick
import QtQuick.Shapes
import qs.config

Item {
    id: m
    property bool hovered: false
    property color color: Theme.fg
    property color dot: Theme.accent
    implicitWidth: 20
    implicitHeight: 20

    // Drawn on a 32 × 32 grid, scaled to size.
    readonly property real u: width / 32

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: m.color
            PathSvg {
                path: `M ${6 * m.u} ${29 * m.u} L ${6 * m.u} ${11 * m.u} Q ${6 * m.u} ${3 * m.u} ${14 * m.u} ${3 * m.u}`
                    + ` L ${27 * m.u} ${3 * m.u} L ${27 * m.u} ${9 * m.u} L ${14.5 * m.u} ${9 * m.u}`
                    + ` Q ${12 * m.u} ${9 * m.u} ${12 * m.u} ${11.5 * m.u} L ${12 * m.u} ${29 * m.u} Z`
            }
        }
    }
    Rectangle {
        x: 15 * m.u
        y: 14 * m.u
        width: 6 * m.u
        height: width
        radius: m.u
        color: m.dot
        rotation: m.hovered ? 45 : 0
        scale: m.hovered ? 0.82 : 1
        Behavior on rotation { Anim { duration: Theme.slow } }
        Behavior on scale { Anim { duration: Theme.slow } }
    }
}
