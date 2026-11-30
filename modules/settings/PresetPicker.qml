import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.modules.wallpaper

// Colour presets as cards: each previews the current wallpaper style in that preset's colours.
// With an image wallpaper, a "Wallpaper" card comes first: colours picked from that image.
// Picking one clears any manual colour overrides, which would otherwise mask it.
GridLayout {
    id: grid
    columns: Math.max(2, Math.floor(width / 190))
    columnSpacing: 10
    rowSpacing: 10
    readonly property string style: Config.wallpaper.source.startsWith("builtin:") ? Config.wallpaper.source.slice(8) : "glow"

    Repeater {
        model: (WallColors.usable ? ["wallpaper"] : []).concat(Theme.presetOrder)
        MouseArea {
            id: card
            required property string modelData
            readonly property bool fromWall: modelData === "wallpaper"
            readonly property var p: fromWall ? WallColors.preset ?? Theme.presets.mono : Theme.presets[modelData]
            readonly property bool on: Config.appearance.palette === modelData
            Layout.fillWidth: true
            implicitHeight: 104
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                const a = Config.appearance;
                a.palette = modelData;
                a.accent = ""; a.accent2 = ""; a.background = ""; a.foreground = "";
            }

            Rectangle {
                id: frame
                anchors.fill: parent
                radius: Theme.radiusSmall
                color: "transparent"
                clip: true
                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    visible: card.fromWall
                    source: card.fromWall ? "file://" + WallColors.source : ""
                    sourceSize.width: 400
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Builtin {
                    visible: !card.fromWall
                    anchors.fill: parent
                    anchors.margins: 1
                    name: grid.style
                    designWidth: 900
                    bg: Theme.light ? card.p.lbg : card.p.bg
                    fg: Theme.light ? "#0c0c0f" : "#f3f3f0"
                    accent: Theme.light ? card.p.laccent : card.p.accent
                    accent2: Theme.light ? card.p.laccent2 : card.p.accent2
                }
            }
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 12
                spacing: 6
                Text {
                    text: card.p.name
                    color: Theme.light ? "#0c0c0f" : "#f3f3f0"
                    font.family: Theme.mono
                    font.pixelSize: Theme.fs(10)
                    font.letterSpacing: 0.6
                    font.capitalization: Font.AllUppercase
                    Layout.fillWidth: true
                }
                Repeater {
                    model: Theme.light ? [card.p.laccent, card.p.laccent2] : [card.p.accent, card.p.accent2]
                    Rectangle { required property string modelData; width: 10; height: 10; radius: 2; color: modelData }
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusSmall
                color: "transparent"
                border.width: card.on ? 2 : 1
                border.color: card.on ? Theme.accent : card.containsMouse ? Theme.line2 : Theme.line
                Behavior on border.color { CAnim {} }
            }
            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 10
                width: 6; height: 6
                color: Theme.light ? card.p.laccent : card.p.accent
                scale: card.on ? 1 : 0
                Behavior on scale { Anim {} }
            }
        }
    }
}
