import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

ColumnLayout {
    id: page
    spacing: 0
    readonly property var v: Config.visualizer
    readonly property var styles: [["bars", "Bars"], ["mirror", "Mirror"], ["line", "Line"], ["wave", "Wave"], ["waveform", "Waveform"], ["blocks", "Blocks"]]

    SectionLabel { no: "A"; text: "Audio visualizer"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    T {
        Layout.fillWidth: true
        Layout.bottomMargin: 12
        wrapMode: Text.Wrap
        color: Theme.mute
        size: 12.5
        text: Spectrum.available
            ? (Spectrum.playing ? "Live previews of each style. Pick one for the media popup, lock screen and desktop." : "Play some music to see the previews move.")
            : "Needs cava (pacman -S cava). Without it, the bar shows static level bars."
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: 10
        rowSpacing: 10
        Repeater {
            model: page.styles
            MouseArea {
                id: card
                required property var modelData
                readonly property bool on: page.v.style === modelData[0]
                Layout.fillWidth: true
                implicitHeight: 112
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: page.v.style = modelData[0]
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusSmall
                    color: card.on ? Theme.alpha(Theme.accent, 0.06) : "transparent"
                    border.width: card.on ? 2 : 1
                    border.color: card.on ? Theme.accent : card.containsMouse ? Theme.line2 : Theme.line
                    Behavior on border.color { CAnim {} }
                }
                Visualizer {
                    x: 14; y: 14
                    width: parent.width - 28
                    height: parent.height - 44
                    style: card.modelData[0]
                    count: card.modelData[0] === "blocks" ? 16 : 24
                }
                Mono { x: 14; y: parent.height - 24; text: card.modelData[1]; color: card.on ? Theme.fg : Theme.mute; size: 9.5 }
            }
        }
    }

    SectionLabel { no: "B"; text: "Where"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SChoice {
        section: "visualizer"; key: "source"
        title: "Listens to"
        desc: "The player: only the music, so voice chat and games don't move it. Everything: all sound going to your speakers."
        options: [{ value: "player", label: "The player" }, { value: "all", label: "Everything" }]
        current: page.v.source
        onPicked: x => page.v.source = x
    }
    SToggle { section: "visualizer"; key: "inBar"; title: "In the bar"; desc: "Next to the playing track."; checked: page.v.inBar; onToggled: x => page.v.inBar = x }
    SChoice {
        visible: page.v.inBar
        section: "visualizer"; key: "barStyle"
        title: "Bar style"
        options: [{ value: "bars", label: "Bars" }, { value: "mirror", label: "Mirror" }, { value: "wave", label: "Wave" }, { value: "blocks", label: "Blocks" }]
        current: page.v.barStyle
        onPicked: x => page.v.barStyle = x
    }
    SToggle { section: "visualizer"; key: "inPanel"; title: "In the media popup"; checked: page.v.inPanel; onToggled: x => page.v.inPanel = x }
    SToggle { section: "visualizer"; key: "onLock"; title: "On the lock screen"; desc: "Faint, along the bottom."; checked: page.v.onLock; onToggled: x => page.v.onLock = x }
    SToggle { section: "visualizer"; key: "onDesktop"; title: "On the desktop"; desc: "A strip along the bottom, behind your windows, while music plays."; checked: page.v.onDesktop; onToggled: x => page.v.onDesktop = x }

    SectionLabel { no: "C"; text: "Behaviour"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SToggle { section: "visualizer"; key: "onlyWhilePlaying"; title: "Only while a player is playing"; desc: "Off: also reacts to games, videos and calls (cava keeps running)."; checked: page.v.onlyWhilePlaying; onToggled: x => page.v.onlyWhilePlaying = x }
    SSlider { section: "visualizer"; key: "fps"; title: "Frame rate"; desc: "Redraws happen at this rate, not the monitor's. Lower is lighter."; value: page.v.fps; from: 15; to: 60; step: 5; suffix: " fps"; onMoved: x => page.v.fps = x }
    SSlider { section: "visualizer"; key: "bands"; title: "Detail"; desc: "Frequency bands analysed."; value: page.v.bands; from: 16; to: 96; step: 8; onMoved: x => page.v.bands = x }

    SectionLabel { no: "D"; text: "Graphs"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SToggle { section: "graphs"; key: "inBar"; title: "CPU and memory graphs in the bar"; desc: "Tiny history lines next to the figures. The system popup always shows them."; checked: Config.graphs.inBar; onToggled: x => Config.graphs.inBar = x }
    SSlider { section: "graphs"; key: "history"; title: "History length"; desc: "Samples kept; one per resource-sampling interval (Settings → General)."; value: Config.graphs.history; from: 20; to: 180; step: 10; onMoved: x => Config.graphs.history = x }
}
