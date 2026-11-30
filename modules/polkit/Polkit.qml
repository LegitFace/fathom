import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import qs.config
import qs.services

// Polkit agent: the "Authentication required" prompt apps get when they need admin rights
// (pkexec, disk tools, Nautilus admin, software updates). Shown over the focused screen, modal.
// Only one agent can be registered per session; if another already is, this one stays idle.
Scope {
    id: root

    PolkitAgent {
        id: agent
        onIsRegisteredChanged: console.info("polkit: agent " + (isRegistered ? "registered" : "not registered (another agent is active?)"))
    }
    readonly property bool active: agent.isActive && agent.flow !== null

    // Hidden first, destroyed a moment later: a focused layer surface destroyed in the same
    // instant it closes can crash Qt's Wayland client (see services/Capture.qml).
    onActiveChanged: if (!active) linger.restart()
    Timer { id: linger; interval: 600 }

    LazyLoader {
        active: root.active || linger.running
        PanelWindow {
            id: win
            visible: root.active
            screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "fathom-polkit"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.35 }
            MouseArea { anchors.fill: parent }       // modal: clicks around it do nothing
            PolkitCard {
                id: card
                anchors.centerIn: parent
                flow: agent.flow
                onCancel: agent.flow?.cancelAuthenticationRequest()
                Component.onCompleted: focusInput()
            }
            onVisibleChanged: if (visible) card.focusInput()
        }
    }
}
