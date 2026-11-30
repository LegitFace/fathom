import QtQuick
import qs.config

MouseArea {
    id: r
    property bool selected: false
    property color accent: Theme.accent
    property bool lineBelow: true
    property real pad: 10
    default property alias content: holder.data
    readonly property bool hot: selected || containsMouse
    implicitHeight: 44
    implicitWidth: 200
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        transformOrigin: Item.Left
        scale: r.hot ? 1 : 0
        opacity: r.hot ? 1 : 0
        Behavior on scale { Anim { duration: Theme.slow } }
        Behavior on opacity { Anim { duration: Theme.fast } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.alpha(r.accent, 0.14) }
            GradientStop { position: 0.7; color: Theme.alpha(r.accent, 0) }
        }
    }
    Item {
        id: holder
        anchors.fill: parent
        anchors.leftMargin: r.hot ? r.pad : 0
        Behavior on anchors.leftMargin { Anim {} }
    }
    Rectangle {
        visible: r.lineBelow
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.line
    }
}
