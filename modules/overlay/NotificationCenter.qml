import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import qs.modules.notifications

Surface {
    id: root
    implicitWidth: Config.notifications.width + 20
    implicitHeight: Math.min(col.implicitHeight + 36, 760)
    Component.onCompleted: Notifs.seen = true

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Mono { text: "Notifications"; color: Theme.fg }
            Mono { text: String(Notifs.count).padStart(2, "0"); color: Theme.dim }
            Item { Layout.fillWidth: true }
            Mono { text: "DND"; color: Config.notifications.dnd ? Theme.accent : Theme.mute }
            Toggle { checked: Config.notifications.dnd; onToggled: Notifs.toggleDnd() }
            IconButton { icon: "trash-2"; size: 14; visible: Notifs.count > 0; onClicked: Notifs.clearAll() }
        }
        Divider {}

        Flickable {
            id: notifFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: list.implicitHeight
            contentHeight: list.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            SmoothScroll { flick: notifFlick }

            ColumnLayout {
                id: list
                width: parent.width
                spacing: 10
                Repeater {
                    model: Notifs.groups()
                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        RowLayout {
                            visible: Config.notifications.groupByApp
                            Layout.fillWidth: true
                            Mono { text: modelData.app; color: Theme.accent; Layout.fillWidth: true }
                            Mono { text: modelData.items.length > 1 ? modelData.items.length + " items" : ""; color: Theme.dim }
                            IconButton { icon: Notifs.isMuted(modelData.app) ? "bell-off" : "bell"; size: 12; tint: Notifs.isMuted(modelData.app) ? Theme.danger : Theme.mute; onClicked: Notifs.setMuted(modelData.app, !Notifs.isMuted(modelData.app)) }
                            IconButton { icon: "x"; size: 12; onClicked: Notifs.clearApp(modelData.app) }
                        }
                        Repeater {
                            model: modelData.items
                            Rectangle {
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                implicitHeight: nc.implicitHeight
                                radius: Theme.radiusSmall
                                color: Theme.alpha(Theme.fg, 0.025)
                                border.width: 1
                                border.color: Theme.line
                                Layout.topMargin: index > 0 ? 6 : 0
                                NotificationCard {
                                    id: nc
                                    width: parent.width
                                    entry: parent.modelData
                                    compact: Config.notifications.groupByApp
                                }
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            visible: Notifs.count === 0
            Layout.fillWidth: true
            Layout.topMargin: 18
            Layout.bottomMargin: 18
            spacing: 8
            Icon { name: Config.notifications.dnd ? "bell-off" : "bell"; size: 22; color: Theme.dim; Layout.alignment: Qt.AlignHCenter }
            Mono { text: "All clear"; color: Theme.dim; Layout.alignment: Qt.AlignHCenter }
        }
    }
}
