import QtQuick
import QtQuick.Effects
import qs.config

Item {
    id: s
    property alias color: bg.color
    property alias radius: bg.radius
    property alias border: bg.border
    property bool shadow: Theme.shadows
    property bool bare: false        // content only; something else draws the ground (popup frame)
    default property alias content: bg.data

    RectangularShadow {
        anchors.fill: bg
        visible: s.shadow && !s.bare
        radius: bg.radius
        blur: 40
        spread: -6
        offset.y: 14
        color: Qt.rgba(0, 0, 0, Theme.light ? 0.18 : 0.6)
        cached: true
    }
    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.radius
        color: s.bare ? "transparent" : Theme.panel
        border.width: s.bare ? 0 : 1
        border.color: Theme.line2
        Glow {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, parent.radius - 1)
            visible: !s.bare && strength > 0 && !Config.general.lowResource
        }
    }
}
