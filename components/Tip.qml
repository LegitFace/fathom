import QtQuick
import Quickshell
import qs.config

PopupWindow {
    id: tip
    required property Item target
    property string text
    anchor.item: target
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 8
    visible: true
    color: "transparent"
    implicitWidth: label.implicitWidth + 22
    implicitHeight: 26

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.alpha(Theme.bg2, 0.96)
        border.width: 1
        border.color: Theme.line2
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
        Mono { id: label; anchors.centerIn: parent; text: tip.text; color: Theme.fg; size: 9.5 }
    }
}
