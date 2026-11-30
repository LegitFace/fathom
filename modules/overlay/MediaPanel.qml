import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services
import qs.components

Surface {
    id: root
    implicitWidth: 380
    implicitHeight: col.implicitHeight + 40
    readonly property var p: Media.active

    Component.onCompleted: Media.watchers++
    Component.onDestruction: Media.watchers--

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 20
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            Rectangle {
                implicitWidth: 92
                implicitHeight: 92
                radius: Theme.radiusSmall
                color: Theme.bg3
                border.width: 1
                border.color: Theme.line2
                clip: true
                Image {
                    id: art
                    anchors.fill: parent
                    anchors.margins: 1
                    source: root.p?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(184, 184)
                    asynchronous: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: art
                    source: art
                    visible: art.status === Image.Ready
                    maskEnabled: true
                    maskSource: artMask
                }
                Rectangle { id: artMask; anchors.fill: art; radius: Theme.radiusSmall - 1; visible: false; layer.enabled: true }
                Icon { anchors.centerIn: parent; name: "music"; size: 26; color: Theme.dim; visible: art.status !== Image.Ready }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Rise { index: 2 }
                Mono { text: root.p?.identity ?? ""; color: Theme.accent2; Layout.fillWidth: true }
                T { text: root.p?.trackTitle || "Nothing playing"; size: 17; weight: Font.Bold; font.letterSpacing: -0.5; Layout.fillWidth: true }
                T { text: root.p?.trackArtist ?? ""; color: Theme.mute; Layout.fillWidth: true }
                T { text: root.p?.trackAlbum ?? ""; color: Theme.dim; size: 11.5; Layout.fillWidth: true; visible: text !== "" }
            }
        }

        // Only exists when enabled, so cava doesn't run for a hidden one.
        Loader {
            active: Config.visualizer.inPanel && Spectrum.available
            visible: active
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            sourceComponent: Visualizer {
                count: style === "blocks" ? 24 : 36
                Rise { index: 3 }
            }
        }

        ColumnLayout {
            visible: Media.lengthOf(root.p) > 0
            Layout.fillWidth: true
            spacing: 4
            Slider {
                Layout.fillWidth: true
                value: root.p?.position ?? 0
                to: Math.max(1, Media.lengthOf(root.p))
                fillColor: Theme.accent
                enabled: root.p?.canSeek ?? false
                onMoved: v => { root.p.position = v; }
            }
            RowLayout {
                Layout.fillWidth: true
                Mono { text: Media.fmt(root.p?.position ?? 0) }
                Item { Layout.fillWidth: true }
                Mono { text: Media.fmt(Media.lengthOf(root.p)) }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            IconButton { icon: "skip-back"; enabled: root.p?.canGoPrevious ?? false; opacity: enabled ? 1 : 0.4; onClicked: root.p.previous() }
            PillButton {
                solid: true
                icon: root.p?.isPlaying ? "pause" : "play"
                text: root.p?.isPlaying ? "Pause" : "Play"
                onClicked: root.p?.togglePlaying()
            }
            IconButton { icon: "skip-forward"; enabled: root.p?.canGoNext ?? false; opacity: enabled ? 1 : 0.4; onClicked: root.p.next() }
            Item { Layout.fillWidth: true }
            Icon { visible: root.p?.volumeSupported ?? false; name: "volume-2"; size: 14; color: Theme.mute }
            Slider {
                visible: root.p?.volumeSupported ?? false
                implicitWidth: 80
                value: root.p?.volume ?? 0
                onMoved: v => { root.p.volume = v; }
            }
        }

        // More than one player: pick which one the bar follows.
        ColumnLayout {
            visible: Media.players.length > 1
            Layout.fillWidth: true
            spacing: 0
            SectionLabel { text: "Players"; Layout.fillWidth: true; Layout.bottomMargin: 4 }
            Repeater {
                model: Media.players
                ListRow {
                    id: playerRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 36
                    selected: modelData === root.p
                    accent: Theme.accent2
                    onClicked: Media.select(modelData)
                    Mono { x: 6; anchors.verticalCenter: parent.verticalCenter; text: playerRow.modelData.identity; color: playerRow.selected ? Theme.fg : Theme.mute }
                    Icon { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; name: playerRow.modelData.isPlaying ? "play" : "pause"; size: 12; color: Theme.dim }
                }
            }
        }
    }
}
