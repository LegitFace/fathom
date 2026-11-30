import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// The window only exists while it's showing.
Scope {
    id: win
    property string kind: "volume"
    property bool shown: false
    property real progress: shown ? 1 : 0
    Behavior on progress { NumberAnimation { duration: win.shown ? Theme.reveal : Theme.med; easing.type: Easing.OutCubic } }

    function show(k) {
        if (!Config.general.osd) return;
        kind = k;
        shown = true;
        hide.restart();
    }
    Timer { id: hide; interval: 1400; onTriggered: win.shown = false }

    // Skip the burst of change signals while PipeWire settles at startup.
    property bool armed: false
    Timer { running: true; interval: 1500; onTriggered: win.armed = true }
    Connections {
        target: Audio
        function onChanged(k) { if (win.armed) win.show(k); }
    }
    Connections {
        target: Brightness
        function onChanged() { win.show("brightness"); }
    }

    readonly property real value: kind === "mic" ? Audio.micVolume : kind === "brightness" ? Brightness.value : Audio.volume
    readonly property bool muted: kind === "mic" ? Audio.micMuted : kind === "volume" ? Audio.muted : false

    LazyLoader {
        active: win.shown || win.progress > 0
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === (Config.onlyOutput || Compositor.focusedOutput)) ?? Quickshell.screens[0]
            color: "transparent"
            anchors.bottom: true
            margins.bottom: 72
            implicitWidth: 300
            implicitHeight: 52
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "fathom-osd"
            mask: Region {}

            Surface {
                anchors.fill: parent
                radius: height / 2
                opacity: win.progress
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 20
                    spacing: 14
                    Icon {
                        name: win.kind === "brightness" ? "sun" : win.kind === "mic" ? (win.muted ? "mic-off" : "mic") : Audio.icon(win.value, win.muted)
                        color: win.muted ? Theme.danger : Theme.fg
                    }
                    Row {
                        id: meter
                        Layout.fillWidth: true
                        readonly property int segments: 20
                        readonly property real cell: (width - spacing * (segments - 1)) / segments
                        spacing: 3
                        Repeater {
                            model: meter.segments
                            Rectangle {
                                required property int index
                                readonly property bool on: (index + 0.5) / meter.segments <= Math.min(1, win.value)
                                width: meter.cell
                                height: 8
                                radius: 1.5
                                color: win.muted ? Theme.dim : win.value > 1 && index >= meter.segments * (2 - win.value) ? Theme.danger
                                    : index === Math.ceil(win.value * meter.segments) - 1 ? Theme.accent : Theme.fg
                                opacity: on ? 1 : 0.12
                                Behavior on opacity { Anim { duration: Theme.fast } }
                            }
                        }
                    }
                    Mono { text: win.muted ? "Muted" : Math.round(win.value * 100); color: Theme.fg; Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
                }
            }
        }
    }
}
