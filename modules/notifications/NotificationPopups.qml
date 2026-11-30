import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Toasts on the focused output. A ListView over a ScriptModel gives real enter, exit and
// reflow animations. The window is a fixed column; input and blur are masked to the cards,
// so the empty part never steals clicks.
PanelWindow {
    id: win
    readonly property var c: Config.notifications
    readonly property var shown: Notifs.popups.slice(0, c.maxPopups)
    readonly property string pos: c.position
    readonly property bool atBottom: pos.startsWith("bottom")
    readonly property bool fromLeft: pos.endsWith("left")

    screen: Quickshell.screens.find(s => s.name === (Config.onlyOutput || Compositor.focusedOutput)) ?? Quickshell.screens[0]
    // Stay mapped while the last card animates out.
    visible: (shown.length > 0 || linger.running) && Shell.panel !== "notifications"
    onShownChanged: if (shown.length === 0) linger.restart()
    Timer { id: linger; interval: Theme.slow + 50 }

    color: "transparent"
    anchors {
        top: !win.atBottom
        bottom: win.atBottom
        left: win.pos.endsWith("left")
        right: win.pos.endsWith("right")
    }
    margins { top: 8; bottom: 8; left: 8; right: 8 }
    implicitWidth: c.width + 16
    implicitHeight: Math.min(screen?.height ?? 1080, 900)
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "fathom-notifications"

    mask: Region { regions: list.regions }
    BackgroundEffect.blurRegion: Theme.blur ? blurArea : null
    Region { id: blurArea; regions: list.regions }

    ListView {
        id: list
        x: 8
        y: 8
        width: win.c.width
        height: parent.height - 16
        spacing: 8
        interactive: false
        verticalLayoutDirection: win.atBottom ? ListView.BottomToTop : ListView.TopToBottom
        property list<Region> regions: []

        model: ScriptModel { values: win.shown }

        // In place: cards fade in where they land and fade out where they are;
        // only the remaining stack moves, to close the gap.
        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.reveal + 40; easing.type: Easing.OutCubic }
        }
        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: Theme.med; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; to: 1; duration: Theme.fast }
        }

        delegate: Surface {
            id: toast
            required property var modelData
            width: list.width
            height: card.implicitHeight
            border.color: card.critical ? Theme.alpha(Theme.danger, 0.6) : Theme.line2

            NotificationCard {
                id: card
                width: parent.width
                entry: toast.modelData
                popup: true
            }
            Rectangle {
                visible: toast.modelData.timer.running
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 1
                x: Theme.radius
                height: 1
                color: Theme.accent
                opacity: 0.7
                NumberAnimation on width {
                    running: toast.modelData.timer.running && Theme.motion
                    from: toast.width - Theme.radius * 2
                    to: 0
                    duration: toast.modelData.timeout
                }
            }
            MouseArea {
                anchors.fill: parent
                z: -1
                acceptedButtons: Qt.RightButton | Qt.MiddleButton
                onClicked: Notifs.dismiss(toast.modelData)
            }

            Region { id: reg; item: toast; radius: Theme.radius }
            Component.onCompleted: list.regions = Array.from(list.regions).concat([reg])
            Component.onDestruction: list.regions = Array.from(list.regions).filter(r => r !== reg)
        }
    }
}
