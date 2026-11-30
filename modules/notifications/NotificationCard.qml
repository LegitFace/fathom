import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.config
import qs.services
import qs.components

// One notification. `entry` is a Notifs entry (survives the live Notification closing).
Item {
    id: card
    required property var entry
    property bool compact: false          // inside a group in the center: no app header
    property bool popup: false
    readonly property bool critical: entry.urgency === NotificationUrgency.Critical
    implicitHeight: body.implicitHeight + 28
    implicitWidth: 360

    HoverHandler { id: hover }
    Binding { target: card.entry.timer; property: "running"; value: false; when: card.popup && hover.hovered }

    Rectangle {
        visible: card.critical
        width: 2
        height: parent.height - 24
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.danger
    }

    RowLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        anchors.leftMargin: 16
        spacing: 12

        IconImage {
            Layout.alignment: Qt.AlignTop
            implicitSize: 34
            visible: source != ""
            asynchronous: true
            source: {
                const e = card.entry;
                if (e.image) return e.image;
                if (!e.appIcon) return "";
                return Apps.iconFor(e.appIcon);
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                Mono { opacity: card.compact ? 0 : 1; text: card.entry.app; color: card.critical ? Theme.danger : Theme.accent; size: 9.5; Layout.fillWidth: true }
                Mono { text: Qt.formatTime(card.entry.time, "HH:mm"); color: Theme.dim; size: 9.5 }
            }
            T {
                Layout.fillWidth: true
                text: card.entry.summary
                size: 13.5
                weight: Font.DemiBold
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
            T {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.entry.body
                textFormat: Text.StyledText
                color: Theme.mute
                size: 12.5
                wrapMode: Text.Wrap
                maximumLineCount: card.popup ? 4 : 8
                linkColor: Theme.accent2
                onLinkActivated: l => Session.spawn(["xdg-open", l])
            }
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: card.entry.actions.length > 0
                spacing: 6
                Repeater {
                    model: card.entry.actions
                    PillButton {
                        required property var modelData
                        implicitHeight: 28
                        text: modelData.text || "Open"
                        onClicked: card.entry.invoke(modelData)
                    }
                }
            }
        }
    }

    IconButton {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        icon: "x"
        size: 13
        opacity: hover.hovered ? 1 : 0
        Behavior on opacity { Anim { duration: Theme.fast } }
        onClicked: Notifs.dismiss(card.entry)
    }
}
