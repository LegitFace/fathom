import QtQuick
import qs.config

Rectangle {
    id: f
    property alias text: input.text
    property alias input: input
    property string placeholder
    property string icon
    property bool mono: false
    signal accepted()
    signal keyPressed(var event)   // set event.accepted to consume
    signal focusLost()
    implicitWidth: 200
    implicitHeight: 36
    radius: height / 2
    color: Theme.alpha(Theme.fg, 0.04)
    border.width: 1
    border.color: input.activeFocus ? Theme.mute : Theme.line2
    Behavior on border.color { CAnim {} }

    Icon {
        id: ic
        visible: f.icon !== ""
        name: f.icon
        size: 15
        color: Theme.mute
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
    }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: f.icon ? 38 : 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.fg
        selectionColor: Theme.fg
        selectedTextColor: Theme.bg
        font.family: f.mono ? Theme.mono : Theme.sans
        font.pixelSize: Theme.fs(13)
        clip: true
        onAccepted: f.accepted()
        Keys.onPressed: e => f.keyPressed(e)
        onActiveFocusChanged: if (!activeFocus) f.focusLost()
        T {
            anchors.fill: parent
            text: f.placeholder
            color: Theme.dim
            visible: !input.text && !input.preeditText
            font.family: input.font.family
        }
    }
}
