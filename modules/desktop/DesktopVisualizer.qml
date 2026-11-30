import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Its own small window, so each frame redraws only this strip, not the whole wallpaper.
PanelWindow {
    required property ShellScreen modelData
    screen: modelData
    anchors { bottom: true; left: true; right: true }
    implicitHeight: 180
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "fathom-visualizer"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Visualizer {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        count: style === "blocks" ? 64 : 72
        opacity: 0.5
    }
}
