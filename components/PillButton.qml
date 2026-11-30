import QtQuick
import qs.config

MouseArea {
    id: b
    property string text
    property string icon
    property bool solid: false
    property color fill: solid ? Theme.accent : Theme.fg
    property bool danger: false
    implicitWidth: row.implicitWidth + 32
    implicitHeight: 36
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    readonly property color base: solid ? (danger ? Theme.danger : Theme.fg) : "transparent"
    readonly property color ink: containsMouse ? (solid ? Theme.onAccent : danger ? "#ffffff" : Theme.bg)
        : (solid ? Theme.bg : danger ? Theme.danger : Theme.fg)

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: height / 2
        color: b.base
        border.width: b.solid ? 0 : 1
        border.color: b.danger ? Theme.alpha(Theme.danger, 0.5) : Theme.line2
        clip: true
        Rectangle {
            width: parent.width
            height: parent.height
            radius: parent.radius
            color: b.danger ? Theme.danger : b.fill
            y: b.containsMouse ? 0 : parent.height + 1
            Behavior on y { Anim { duration: Theme.slow } }
        }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon { name: b.icon; visible: b.icon !== ""; size: 15; color: b.ink; anchors.verticalCenter: parent.verticalCenter; Behavior on color { CAnim {} } }
        T { text: b.text; size: 13; weight: Font.DemiBold; color: b.ink; anchors.verticalCenter: parent.verticalCenter; Behavior on color { CAnim {} } }
    }
    scale: pressed ? 0.97 : 1
    Behavior on scale { Anim { duration: Theme.fast } }
}
