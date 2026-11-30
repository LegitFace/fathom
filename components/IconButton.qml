import QtQuick
import Quickshell
import qs.config

MouseArea {
    id: b
    property string icon
    property real size: 16
    property bool active: false
    property color tint: Theme.fg
    property string label: ""
    property string tip: ""                 // hover label, after a short delay
    implicitWidth: label ? row.implicitWidth + 18 : 30
    implicitHeight: 30
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    Timer { id: tipDelay; interval: 550; onTriggered: tipLoader.active = true }
    onContainsMouseChanged: {
        if (containsMouse && tip) tipDelay.restart();
        else { tipDelay.stop(); tipLoader.active = false; }
    }
    onPressed: { tipDelay.stop(); tipLoader.active = false; }
    LazyLoader {
        id: tipLoader
        Tip { target: b; text: b.tip }
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: b.active ? Theme.alpha(Theme.accent, 0.16) : b.containsMouse ? Theme.hover : "transparent"
        Behavior on color { CAnim {} }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: b.icon
            size: b.size
            color: b.active ? Theme.accent : b.tint
            Behavior on color { CAnim {} }
        }
        Mono {
            anchors.verticalCenter: parent.verticalCenter
            visible: b.label !== ""
            text: b.label
            color: b.containsMouse || b.active ? Theme.fg : Theme.mute
        }
    }
}
