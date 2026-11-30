import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Popup host for one output. Created when a popup opens and destroyed after it closes
// (shell.qml), so its full-screen buffers don't sit in memory while idle.
// Motion is in place: the surface unrolls from the bar edge (or from its centre), then the
// popup's parts fade in one after another; closing rolls it back up while it fades. Nothing
// slides or flies. The blur follows the uncovered part, so it grows and shrinks with it.
PanelWindow {
    id: ov
    required property ShellScreen modelData
    screen: modelData

    readonly property bool open: Shell.panel !== "" && Shell.screen === modelData.name
    // Set once here, then by onPanelChanged (a binding would update before the handler runs,
    // and the switch would never be noticed).
    property string current
    readonly property bool barBottom: Config.barFor(modelData.name).position === "bottom"
    readonly property bool centered: current === "launcher" || current === "power" || current === "clipboard"

    Connections {
        target: Shell
        function onPanelChanged() {
            if (ov.open && Shell.panel !== ov.current) {
                ov.current = Shell.panel;
                ov.rollOut(0);           // switching popups rebuilds in place
            }
        }
    }

    // Fade: in with the unroll (decelerating), out with the roll-up (accelerating away).
    property real progress: 0
    Behavior on progress { NumberAnimation { duration: ov.open ? Theme.unroll : Theme.fast; easing.type: ov.open ? Easing.OutCubic : Easing.InQuad } }
    Component.onCompleted: {
        current = Shell.panel;
        progress = Qt.binding(() => ov.open ? 1 : 0);
        rollOut(0);
    }
    // Reopened while closing: roll back out from wherever it is, not from nothing.
    onOpenChanged: {
        if (open) rollOut(unrollP);
        else if (Theme.motion) { unroll.stop(); rollUp.restart(); }
    }

    // 0 → 1: how much of the surface is uncovered.
    property real unrollP: Theme.motion ? 0 : 1
    function rollOut(from) {
        rollUp.stop();
        unroll.from = Theme.motion ? from : 1;
        unroll.restart();
    }
    NumberAnimation {
        id: unroll
        target: ov
        property: "unrollP"
        to: 1
        duration: Theme.unroll
        easing.type: Easing.OutCubic
    }
    // Closing: back into the edge it came from. Matches the host's linger (Theme.fast + 80).
    NumberAnimation {
        id: rollUp
        target: ov
        property: "unrollP"
        to: 0
        duration: Theme.fast
        easing.type: Easing.InCubic
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "fathom-popup"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Blur follows the uncovered part, so it grows with the popup instead of appearing at the end.
    BackgroundEffect.blurRegion: Theme.blur && unrollP > 0.02 ? blurArea : null
    Region { id: blurArea; x: uncover.x; y: uncover.y; width: uncover.width; height: uncover.height; radius: Theme.radius }

    MouseArea {
        anchors.fill: parent
        onClicked: Shell.close()
    }
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: ov.centered ? 0.3 * ov.progress : 0
    }

    readonly property real w: loader.item ? loader.item.implicitWidth : 0
    readonly property real h: loader.item ? loader.item.implicitHeight : 0
    readonly property real tx: ov.centered || Shell.anchorX < 0
        ? Math.round((ov.width - w) / 2)
        : Math.round(Math.max(8, Math.min(ov.width - w - 8, Shell.anchorX - w / 2)))
    readonly property real ty: {
        if (current === "launcher" && Config.launcher.position === "top") return Math.round(ov.height * 0.14);
        if (ov.centered) return Math.round((ov.height - h) / 2.4);
        return ov.barBottom ? ov.height - h - 8 : 8;
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Shell.close()

        // The uncovered part of the popup. It grows from the edge the popup hangs from;
        // the surface inside never moves.
        Item {
            id: uncover
            x: ov.tx
            width: ov.w
            height: Math.round(ov.h * ov.unrollP)
            y: ov.centered ? ov.ty + Math.round(ov.h * (1 - ov.unrollP) / 2)
                : ov.barBottom ? ov.ty + ov.h - height : ov.ty
            clip: ov.unrollP < 1
            opacity: ov.progress

            Surface {
                id: frame
                x: 0
                y: ov.ty - uncover.y
                width: ov.w
                height: ov.h

                // Clicks on the popup must not reach the backdrop.
                MouseArea { anchors.fill: parent }

                Loader {
                    id: loader
                    focus: true
                    sourceComponent: ({
                        launcher: launcher, quicksettings: quick, calendar: calendar, media: media, power: power,
                        clipboard: clipboard, notifications: notifs, system: system, capture: capture, network: network
                    })[ov.current] ?? null
                    onLoaded: item.bare = true
                }
            }
        }
    }

    Component { id: launcher; Launcher {} }
    Component { id: quick; QuickSettings {} }
    Component { id: calendar; CalendarPanel {} }
    Component { id: media; MediaPanel {} }
    Component { id: power; PowerMenu {} }
    Component { id: clipboard; ClipboardPanel {} }
    Component { id: notifs; NotificationCenter {} }
    Component { id: system; SystemPanel {} }
    Component { id: capture; CapturePanel {} }
    Component { id: network; NetworkPanel {} }
}
