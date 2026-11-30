import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// Hex colour with a few presets. Empty value = "use the theme's".
SRow {
    id: r
    property string value
    property color fallback
    property var presets: ["#ff5a2a", "#3dff9a", "#ffc533", "#ff2a2a", "#7fc8ff", "#b58fff", "#f3f3f0"]
    signal picked(string v)
    RowLayout {
        spacing: 6
        Repeater {
            model: r.presets
            MouseArea {
                required property string modelData
                implicitWidth: 18; implicitHeight: 18
                cursorShape: Qt.PointingHandCursor
                onClicked: r.picked(modelData)
                Rectangle {
                    anchors.fill: parent
                    radius: 4
                    color: Theme.parse(parent.modelData)
                    border.width: r.value.toLowerCase() === parent.modelData ? 2 : 1
                    border.color: r.value.toLowerCase() === parent.modelData ? Theme.fg : Theme.line2
                }
            }
        }
        Rectangle { implicitWidth: 1; implicitHeight: 18; color: Theme.line2; Layout.leftMargin: 4; Layout.rightMargin: 4 }
        Rectangle { implicitWidth: 18; implicitHeight: 18; radius: 4; color: r.value ? Theme.parse(r.value) : r.fallback; border.width: 1; border.color: Theme.line2 }
        Field {
            implicitWidth: 112
            implicitHeight: 30
            mono: true
            placeholder: "theme"
            text: r.value
            onAccepted: commit()
            onFocusLost: commit()
            function commit() {
                const t = text.trim();
                if (t === "" || /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(t)) r.picked(t);
                else text = r.value;
            }
        }
    }
}
