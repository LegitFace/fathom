import QtQuick
import qs.config

MouseArea {
    id: t
    property bool checked
    signal toggled(bool value)
    implicitWidth: 36
    implicitHeight: 20
    cursorShape: Qt.PointingHandCursor
    hoverEnabled: true
    onClicked: toggled(!checked)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: t.checked ? Theme.accent : "transparent"
        border.width: 1
        border.color: t.checked ? Theme.accent : (t.containsMouse ? Theme.mute : Theme.line2)
        Behavior on color { CAnim {} }
        Behavior on border.color { CAnim {} }
    }
    Rectangle {
        width: 10; height: 10; radius: 2
        anchors.verticalCenter: parent.verticalCenter
        x: t.checked ? t.width - width - 5 : 5
        color: t.checked ? Theme.onAccent : Theme.mute
        rotation: t.checked ? 90 : 0
        Behavior on x { Anim {} }
        Behavior on rotation { Anim {} }
        Behavior on color { CAnim {} }
    }
}
