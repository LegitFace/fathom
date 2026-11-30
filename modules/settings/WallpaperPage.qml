import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.modules.wallpaper

ColumnLayout {
    id: page
    spacing: 0
    readonly property var w: Config.wallpaper
    property string output: ""          // "" = every monitor
    readonly property string current: output ? Config.wallpaperFor(output) : w.source
    readonly property string folderPath: w.folder.replace(/^~/, Quickshell.env("HOME"))

    function pick(src) { Config.setWallpaper(output, src); }

    component Card: MouseArea {
        id: card
        property string src
        property string label
        default property alias preview: holder.data
        readonly property bool on: page.current === src
        implicitWidth: 192
        implicitHeight: 108 + 26
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: page.pick(src)
        Item {
            id: holder
            width: parent.width
            height: 108
            clip: true
        }
        Rectangle {
            width: parent.width
            height: 108
            radius: Theme.radiusSmall
            color: "transparent"
            border.width: card.on ? 2 : 1
            border.color: card.on ? Theme.accent : card.containsMouse ? Theme.line2 : Theme.line
            Behavior on border.color { CAnim {} }
        }
        Mono {
            y: 108 + 8
            width: parent.width
            text: card.label
            color: card.on ? Theme.fg : Theme.mute
            size: 9.5
        }
    }

    SectionLabel { no: "A"; text: "Wallpaper"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SToggle {
        section: "wallpaper"; key: "enabled"
        title: "Draw the wallpaper"
        desc: "Turn off if another tool (swaybg, swww…) sets your background."
        checked: page.w.enabled
        onToggled: v => page.w.enabled = v
    }
    SChoice {
        title: "Apply to"
        desc: "Pick a monitor to give it its own wallpaper."
        options: [{ value: "", label: "All" }].concat(Quickshell.screens.map(s => ({ value: s.name, label: s.name })))
        current: page.output
        onPicked: v => page.output = v
    }

    SectionLabel { no: "B"; text: "Built in"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 12 }
    Flow {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: [["glow", "Glow"], ["gradient", "Gradient"], ["contour", "Contour"], ["grid", "Grid"], ["plain", "Plain"]]
            Card {
                required property var modelData
                src: "builtin:" + modelData[0]
                label: modelData[1]
                Builtin { anchors.fill: parent; anchors.margins: 1; name: modelData[0]; designWidth: 960 }
            }
        }
    }
    T {
        Layout.topMargin: 10
        text: "Built-ins follow your colour preset (Appearance)."
        color: Theme.dim
        size: 11.5
    }

    SectionLabel { no: "C"; text: "Pictures"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SText {
        section: "wallpaper"; key: "folder"
        title: "Folder"
        fieldWidth: 300
        value: page.w.folder
        onCommitted: v => page.w.folder = v
    }

    // Thumbnails come from bin/wall-cache (streamed, cached), never from decoding the originals here.
    property var thumbs: ({})
    FolderListModel {
        id: files
        folder: "file://" + page.folderPath
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG"]
        showDirs: false
        sortField: FolderListModel.Name
        onStatusChanged: if (status === FolderListModel.Ready) thumbJob.restart()
        onCountChanged: thumbJob.restart()
    }
    Timer {
        id: thumbJob
        interval: 50
        onTriggered: {
            const list = [];
            for (let i = 0; i < files.count; i++) list.push(files.get(i, "filePath"));
            if (!list.length) return;
            thumbProc.command = [Quickshell.shellDir + "/bin/wall-cache", "384x216", "crop"].concat(list);
            thumbProc.running = true;
        }
    }
    Process {
        id: thumbProc
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) {
                    const t = l.indexOf("\t");
                    if (t > 0) m[l.slice(0, t)] = l.slice(t + 1);
                }
                page.thumbs = m;
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        Layout.topMargin: 12
        spacing: 12
        Repeater {
            model: files
            Card {
                required property string filePath
                required property string fileName
                src: filePath
                label: fileName
                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    // Wait for wall-cache (scaled thumbnails with vips, original path otherwise).
                    source: page.thumbs[parent.parent.src] ? "file://" + page.thumbs[parent.parent.src] : ""
                    sourceSize: Qt.size(384, 216)
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { Anim { duration: Theme.med } }
                }
            }
        }
    }
    T {
        visible: files.count === 0
        Layout.topMargin: 6
        text: "No images in " + page.w.folder
        color: Theme.dim
        size: 11.5
    }
    SText {
        title: "Any image"
        desc: "Full path to a PNG, JPEG or WebP."
        fieldWidth: 300
        placeholder: "/path/to/image.png"
        value: page.current.startsWith("builtin:") ? "" : page.current
        onCommitted: v => { if (v.trim()) page.pick(v.trim()); }
    }

    SectionLabel { no: "D"; text: "Look"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SChoice {
        section: "wallpaper"; key: "fill"
        title: "Fit"
        desc: "Images: fill the screen (cropping) or show all of it."
        options: [{ value: "crop", label: "Fill" }, { value: "fit", label: "Fit" }]
        current: page.w.fill
        onPicked: v => page.w.fill = v
    }
    SSlider {
        section: "wallpaper"; key: "dim"
        title: "Darken images"
        value: page.w.dim
        to: 0.8
        step: 0.05
        decimals: 2
        onMoved: v => page.w.dim = v
    }
    SSlider {
        section: "wallpaper"; key: "grain"
        title: "Grain"
        desc: "Film grain on the built-ins."
        value: page.w.grain
        step: 0.1
        decimals: 1
        onMoved: v => page.w.grain = v
    }
}
