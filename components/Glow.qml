import QtQuick
import QtQuick.Shapes
import qs.config

Shape {
    id: g
    property real radius: Theme.radius
    property real strength: Config.appearance.panelGlow
    visible: strength > 0 && !Config.general.lowResource
    preferredRendererType: Shape.CurveRenderer
    readonly property real reach: Math.max(width, height) * 0.95

    component Light: ShapePath {
        id: light
        property real cx
        property real cy
        property color tint
        strokeWidth: -1
        fillGradient: RadialGradient {
            centerX: light.cx; centerY: light.cy; centerRadius: g.reach
            focalX: light.cx; focalY: light.cy
            GradientStop { position: 0; color: light.tint }
            GradientStop { position: 1; color: "transparent" }
        }
        PathRectangle { width: g.width; height: g.height; radius: g.radius }
    }
    // On a pale panel coloured light reads as a stain: only a faint wash of the main accent.
    Light { cx: g.width; cy: 0; tint: Theme.alpha(Theme.accent, (Theme.light ? 0.07 : 0.24) * g.strength) }
    Light { cx: 0; cy: g.height; tint: Theme.alpha(Theme.accent2, (Theme.light ? 0 : 0.12) * g.strength) }
}
