import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// The card after a shot. It unrolls up from its bottom edge, the thumbnail develops in, the border
// flashes the accent once; a hairline counts down to hiding (hover pauses it), then it rolls back
// down. The window only exists while it's showing.
Scope {
    id: root
    property string path: ""
    property bool shown: false
    property real reveal: shown ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.shown ? 260 * Theme.speed : Theme.fast
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.shown ? Theme.enter : Theme.exit
        }
    }
    property real life: 1       // 1 → 0 while it waits to hide
    property real flash: 0      // accent border, fading out after each shot

    Connections {
        target: Capture
        function onShot(p) {
            if (!Config.capture.preview) return;
            root.path = p;
            root.shown = true;
            countdown.restart();
            flashOut.restart();
        }
    }
    NumberAnimation {
        id: countdown
        target: root; property: "life"; from: 1; to: 0; duration: 6000
        onFinished: root.shown = false
    }
    NumberAnimation { id: flashOut; target: root; property: "flash"; from: 1; to: 0; duration: 900; easing.type: Easing.OutCubic }

    LazyLoader {
        active: root.shown || root.reveal > 0
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === (Config.onlyOutput || Compositor.focusedOutput)) ?? Quickshell.screens[0]
            anchors { bottom: true; right: true }
            margins { bottom: 12; right: 12 }
            // Room around the card for its shadow; only the card takes input.
            implicitWidth: card.width + 40
            implicitHeight: card.height + 40
            exclusiveZone: 0
            color: "transparent"
            mask: Region { item: clipper }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "fathom-capture-preview"

            // The uncovered part, growing up from the card's bottom edge; the card itself never moves.
            Item {
                id: clipper
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 20
                width: card.width
                height: Math.round(card.height * root.reveal)
                clip: root.reveal < 1
                opacity: Math.min(1, root.reveal * 1.6)

                Surface {
                    id: card
                    anchors.bottom: parent.bottom
                    width: 340
                    height: col.implicitHeight + 28
                    border.color: Qt.tint(Theme.line2, Theme.alpha(Theme.accent, root.flash))
                    HoverHandler { onHoveredChanged: hovered ? countdown.pause() : countdown.resume() }

                    ColumnLayout {
                        id: col
                        x: 14; y: 14
                        width: parent.width - 28
                        spacing: 12
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: Math.min(190, thumb.paintedHeight || 160)
                            radius: Theme.radiusSmall
                            color: Theme.bg3
                            clip: true
                            Image {
                                id: thumb
                                anchors.fill: parent
                                source: root.path ? "file://" + root.path : ""
                                sourceSize: Qt.size(640, 380)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                cache: false
                                // Develops in: settles from a slight zoom as it fades up.
                                opacity: 0
                                scale: 1.06
                                onStatusChanged: if (status === Image.Ready) develop.restart()
                                ParallelAnimation {
                                    id: develop
                                    NumberAnimation { target: thumb; property: "opacity"; from: 0; to: 1; duration: 320 * Theme.speed; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: thumb; property: "scale"; from: 1.06; to: 1; duration: 520 * Theme.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.enter }
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Capture.open(root.path); root.shown = false; } }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Rise { index: 3 }
                            Rectangle { width: 6; height: 6; color: Theme.accent2 }
                            Mono {
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                text: Config.capture.copy ? "Saved · copied" : "Saved"
                                color: Theme.fg
                            }
                            IconButton { icon: "copy"; size: 14; tip: "Copy"; onClicked: Capture.copy(root.path); Rise { index: 4 } }
                            IconButton { icon: "arrow-up-right"; size: 14; tip: "Open"; onClicked: { Capture.open(root.path); root.shown = false; } Rise { index: 5 } }
                            IconButton { icon: "folder"; size: 14; tip: "Show in folder"; onClicked: { Capture.reveal(root.path); root.shown = false; } Rise { index: 6 } }
                            IconButton { icon: "trash-2"; size: 14; tip: "Delete"; tint: Theme.danger; onClicked: { Capture.remove(root.path); root.shown = false; } Rise { index: 7 } }
                        }
                    }
                    // Time left before it hides.
                    Rectangle {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: Theme.radius
                        width: (parent.width - Theme.radius * 2) * root.life
                        height: 1.5
                        color: Theme.accent
                        opacity: 0.7
                    }
                }
            }
        }
    }
}
