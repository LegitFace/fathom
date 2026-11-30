import QtQuick
import qs.config

// Choice of a few values: [{ value, label }]. Active option is a filled pill that slides.
Rectangle {
    id: s
    property var options: []
    property var current
    signal picked(var value)
    implicitWidth: row.implicitWidth + 6
    implicitHeight: 30
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: Theme.line2

    readonly property int idx: options.findIndex(o => o.value === current)

    Rectangle {
        readonly property Item target: rep.count > 0 && s.idx >= 0 ? rep.itemAt(s.idx) : null
        visible: target !== null
        y: 3
        height: parent.height - 6
        radius: height / 2
        color: Theme.fg
        x: target ? target.x + 3 : 3
        width: target ? target.width : 0
        Behavior on x { Anim {} }
        Behavior on width { Anim {} }
    }
    Row {
        id: row
        x: 3
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            id: rep
            model: s.options
            MouseArea {
                required property var modelData
                required property int index
                width: lbl.implicitWidth + 22
                height: s.height - 6
                cursorShape: Qt.PointingHandCursor
                onClicked: s.picked(modelData.value)
                Mono {
                    id: lbl
                    anchors.centerIn: parent
                    text: modelData.label
                    color: index === s.idx ? Theme.bg : Theme.mute
                    Behavior on color { CAnim {} }
                }
            }
        }
    }
}
