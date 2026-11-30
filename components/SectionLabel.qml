import QtQuick
import QtQuick.Layouts
import qs.config

RowLayout {
    property string no
    property string text
    spacing: 10
    Mono { text: parent.no; color: Theme.dim; visible: text !== "" }
    Mono { text: parent.text; color: Theme.mute }
    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
}
