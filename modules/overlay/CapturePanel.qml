import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

Surface {
    id: root
    implicitWidth: 400
    implicitHeight: col.implicitHeight + 40
    readonly property var c: Config.capture

    component Mode: MouseArea {
        id: m
        property string mode
        property string icon
        property string title
        property string hint
        property int order
        Layout.fillWidth: true
        implicitHeight: 84
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Capture.take(mode)
        Rise { index: m.order }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: m.containsMouse ? Theme.alpha(Theme.accent, 0.1) : "transparent"
            border.width: 1
            border.color: m.containsMouse ? Theme.alpha(Theme.accent, 0.6) : Theme.line2
            Behavior on color { CAnim {} }
            Behavior on border.color { CAnim {} }
        }
        Column {
            anchors.centerIn: parent
            spacing: 6
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: m.icon; size: 20; color: m.containsMouse ? Theme.accent : Theme.fg }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: m.title; size: 12.5; weight: Font.DemiBold }
            Mono { anchors.horizontalCenter: parent.horizontalCenter; text: m.hint; size: 8.5; color: Theme.dim }
        }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            Mono { text: "Capture"; color: Theme.fg; Layout.fillWidth: true }
            IconButton { icon: "folder"; size: 14; onClicked: { Shell.close(); Capture.openFolder(); } }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Mode { mode: "region"; icon: "square-dashed-mouse-pointer"; title: "Region"; hint: "drag or click"; order: 0 }
            Mode { mode: "screen"; icon: "monitor"; title: "Screen"; hint: "focused output"; order: 1 }
            Mode { mode: "window"; icon: "app-window"; title: "Window"; hint: "focused window"; order: 2 }
        }

        RowLayout {
            Layout.fillWidth: true
            Mono { text: "Delay"; Layout.fillWidth: true }
            Segmented {
                options: [{ value: 0, label: "Off" }, { value: 3, label: "3s" }, { value: 5, label: "5s" }, { value: 10, label: "10s" }]
                current: root.c.delay
                onPicked: v => root.c.delay = v
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Mono { text: "Copy to clipboard"; Layout.fillWidth: true }
            Toggle { checked: root.c.copy; onToggled: v => root.c.copy = v }
        }
        RowLayout {
            Layout.fillWidth: true
            Mono { text: "Include pointer"; Layout.fillWidth: true }
            Toggle { checked: root.c.pointer; onToggled: v => root.c.pointer = v }
        }

        SectionLabel { visible: Capture.recent.length > 0; text: "This session"; Layout.fillWidth: true; Layout.topMargin: 4 }
        GridLayout {
            visible: Capture.recent.length > 0
            Layout.fillWidth: true
            columns: 3
            columnSpacing: 8
            rowSpacing: 8
            Repeater {
                model: Capture.recent.slice(0, 6)
                MouseArea {
                    id: shotCell
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: 66
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { Shell.close(); Capture.open(modelData); }
                    Rise { index: shotCell.index + 3 }
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusSmall / 2
                        color: Theme.bg3
                        border.width: 1
                        border.color: shotCell.containsMouse ? Theme.accent : Theme.line
                        clip: true
                        Image {
                            anchors.fill: parent
                            anchors.margins: 1
                            source: "file://" + shotCell.modelData
                            sourceSize: Qt.size(220, 132)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                        }
                    }
                }
            }
        }
    }
}
