import QtQuick
import Quickshell
import qs.config
import qs.services

FloatingWindow {
    title: "Fathom Settings"
    implicitWidth: 1040
    implicitHeight: 740
    minimumSize: Qt.size(820, 520)
    color: Theme.bg
    onVisibleChanged: if (!visible) Shell.settingsOpen = false
    SettingsView { anchors.fill: parent }
}
