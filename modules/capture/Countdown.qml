import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Not part of the picture: it's gone before the capture fires.
LazyLoader {
    active: Capture.countdown > 0
    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === (Config.onlyOutput || Compositor.focusedOutput)) ?? Quickshell.screens[0]
        implicitWidth: 140
        implicitHeight: 140
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "fathom-capture-countdown"
        mask: Region {}
        Surface {
            anchors.fill: parent
            radius: 28
            Text {
                id: n
                anchors.centerIn: parent
                text: Capture.countdown
                color: Theme.fg
                font.family: Theme.pixel
                font.pixelSize: 64
                onTextChanged: pop.restart()
                NumberAnimation on scale { id: pop; from: 1.25; to: 1; duration: 300; easing.type: Easing.OutCubic }
            }
        }
    }
}
