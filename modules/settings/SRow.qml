import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

Item {
    id: r
    objectName: "srow"          // found by settings search
    property string title
    property string desc
    // Set both to get a reset-to-default button whenever the value differs.
    property string section
    property string key
    readonly property bool modified: section !== "" && key !== "" && !Config.isDefault(section, key)
    default property alias control: slot.data
    Layout.fillWidth: true
    implicitHeight: Math.max(58, text.implicitHeight + 26, slot.childrenRect.height + 20)

    ColumnLayout {
        id: text
        anchors.left: parent.left
        anchors.right: resetBtn.left
        anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        T { text: r.title; size: 13.5; weight: Font.Medium; Layout.fillWidth: true }
        T { visible: r.desc !== ""; text: r.desc; color: Theme.mute; size: 11.5; wrapMode: Text.Wrap; Layout.fillWidth: true }
    }
    IconButton {
        id: resetBtn
        anchors.right: slot.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        icon: "rotate-ccw"
        size: 13
        tint: Theme.mute
        enabled: r.modified
        opacity: r.modified ? 1 : 0
        scale: r.modified ? 1 : 0.6
        rotation: r.modified ? 0 : 90
        Behavior on opacity { Anim { duration: Theme.med } }
        Behavior on scale { Anim { duration: Theme.med } }
        Behavior on rotation { Anim { duration: Theme.slow } }
        onClicked: Config.reset(r.section, r.key)
    }
    Item {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }

    // Brief accent wash when settings search jumps here.
    Rectangle {
        id: flash
        anchors.fill: parent
        anchors.leftMargin: -12
        anchors.rightMargin: -12
        z: -1
        radius: Theme.radiusSmall
        color: Theme.alpha(Theme.accent, 0.14)
        opacity: 0
        SequentialAnimation on opacity {
            id: flashAnim
            running: false
            NumberAnimation { to: 1; duration: Theme.fast }
            PauseAnimation { duration: 700 }
            NumberAnimation { to: 0; duration: Theme.slow * 2; easing.type: Easing.OutCubic }
        }
    }
    function highlight() { flashAnim.restart(); }

    Rise { index: r.parent ? Array.prototype.indexOf.call(r.parent.children, r) : 0 }
}
