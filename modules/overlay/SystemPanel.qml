import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components

Surface {
    id: root
    implicitWidth: 420
    implicitHeight: col.implicitHeight + 40

    Component.onCompleted: { SystemStats.ref(); SystemDetail.ref(); }
    Component.onDestruction: { SystemStats.unref(); SystemDetail.unref(); }

    property var info: ["", "", ""]
    Process {
        running: true
        command: ["sh", "-c", "uname -r; cat /proc/sys/kernel/hostname; . /etc/os-release; echo \"$PRETTY_NAME\""]
        stdout: StdioCollector { onStreamFinished: root.info = text.trim().split("\n") }
    }

    readonly property var d: SystemDetail
    readonly property real diskUse: d.diskSize > 0 ? d.diskUsed / d.diskSize : 0

    component Meter: ColumnLayout {
        id: m
        property string label
        property real value
        property string detail
        property string sub
        property var history: []
        property color tint: value > 0.85 ? Theme.danger : Theme.fg
        default property alias extra: more.data
        Layout.fillWidth: true
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            T { text: Math.round(m.value * 100); size: 30; weight: Font.Black; font.letterSpacing: -1.5 }
            Mono { text: "%"; Layout.alignment: Qt.AlignBaseline }
            Item { Layout.fillWidth: true }
            ColumnLayout {
                spacing: 0
                Mono { text: m.label; color: Theme.fg; Layout.alignment: Qt.AlignRight }
                Mono { text: m.detail; visible: text !== ""; Layout.alignment: Qt.AlignRight }
                Mono { text: m.sub; visible: text !== ""; Layout.alignment: Qt.AlignRight }
            }
        }
        Sparkline {
            visible: m.history.length > 1
            Layout.fillWidth: true
            implicitHeight: 38
            values: m.history
            capacity: Config.graphs.history
            color: m.tint === Theme.danger ? Theme.danger : Theme.accent
        }
        Item { id: more; Layout.fillWidth: true; implicitHeight: childrenRect.height; visible: children.length > 0 }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 2
            color: Theme.line2
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, m.value))
                height: parent.height
                color: m.tint
                Behavior on width { Anim { duration: Theme.slow } }
            }
        }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 20
        spacing: 18

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                Rectangle { width: 6; height: 6; color: Theme.accent2 }
                Mono { text: root.info[1] || "System"; color: Theme.fg }
                Item { Layout.fillWidth: true }
                Mono { text: root.d.uptime > 0 ? "Up " + root.d.duration(root.d.uptime) : "" }
            }
            Mono { text: [root.d.cpuModel, root.info[0]].filter(x => x).join(" · "); color: Theme.dim; Layout.fillWidth: true; elide: Text.ElideRight }
        }

        Meter {
            label: "Processor"
            value: SystemStats.cpu
            history: SystemStats.cpuHistory
            detail: [root.d.ghz > 0 ? root.d.ghz.toFixed(2) + " GHz" : "", SystemStats.temp >= 0 ? Math.round(SystemStats.temp) + "°C" : ""].filter(x => x).join(" · ")
            sub: "Load " + root.d.load.map(v => v.toFixed(2)).join(" ")
            Row {
                width: parent.width
                height: 22
                spacing: 3
                Repeater {
                    model: root.d.cores
                    Rectangle {
                        required property real modelData
                        width: (parent.width - parent.spacing * (root.d.cores.length - 1)) / root.d.cores.length
                        height: parent.height
                        radius: 2
                        color: Theme.alpha(Theme.fg, 0.06)
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: Math.max(2, parent.height * parent.modelData)
                            radius: 2
                            color: parent.modelData > 0.85 ? Theme.danger : Theme.accent
                            Behavior on height { Anim { duration: Theme.med } }
                        }
                    }
                }
            }
        }

        Meter {
            visible: root.d.hasGpu
            label: "Graphics"
            value: root.d.gpu
            history: root.d.gpuHistory
            detail: [root.d.gpuTemp >= 0 ? Math.round(root.d.gpuTemp) + "°C" : "", root.d.gpuWatts >= 0 ? Math.round(root.d.gpuWatts) + " W" : ""].filter(x => x).join(" · ")
            sub: root.d.vramTotal > 0 ? "VRAM " + (root.d.vramUsed / 1073741824).toFixed(1) + " / " + (root.d.vramTotal / 1073741824).toFixed(1) + " GB" : ""
        }

        Meter {
            label: "Memory"
            value: SystemStats.mem
            history: SystemStats.memHistory
            detail: SystemStats.memUsedGb.toFixed(1) + " / " + SystemStats.memTotalGb.toFixed(1) + " GB"
            sub: SystemStats.swap > 0.005 ? "Swap " + Math.round(SystemStats.swap * 100) + "%" : ""
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 20
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 4
                Mono { color: Theme.fg; font.letterSpacing: 0.8; text: "Network" }
                T { text: "↓ " + root.d.rate(root.d.rx); size: 15; weight: Font.DemiBold }
                Mono { text: "↑ " + root.d.rate(root.d.tx) }
                Sparkline {
                    Layout.fillWidth: true
                    implicitHeight: 24
                    values: root.d.rxScaled
                    capacity: Config.graphs.history
                    color: Theme.accent2
                    dot: false
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 4
                Mono { color: Theme.fg; font.letterSpacing: 0.8; text: "Disk" }
                T { text: root.d.diskSize > 0 ? root.d.bytes(root.d.diskUsed) + " / " + root.d.bytes(root.d.diskSize) : "—"; size: 15; weight: Font.DemiBold }
                Mono { text: "R " + root.d.rate(root.d.readRate) + " · W " + root.d.rate(root.d.writeRate) }
                Item { Layout.fillWidth: true; implicitHeight: 22 }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 2
                    color: Theme.line2
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, root.diskUse))
                        height: parent.height
                        color: root.diskUse > 0.9 ? Theme.danger : Theme.fg
                        Behavior on width { Anim { duration: Theme.slow } }
                    }
                }
            }
        }

        // The busiest processes right now, as a share of the whole machine.
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: root.d.procs.length > 0
            RowLayout {
                Layout.fillWidth: true
                Mono { color: Theme.fg; font.letterSpacing: 0.8; text: "Top processes"; Layout.fillWidth: true }
                Mono { text: "CPU"; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight }
                Mono { text: "MEM"; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight }
            }
            Repeater {
                model: root.d.procs
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    T { text: modelData.name; size: 12.5; Layout.fillWidth: true; elide: Text.ElideRight }
                    Mono { text: (modelData.cpu * 100).toFixed(1) + "%"; color: Theme.fg; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight }
                    Mono { text: (modelData.mem * 100).toFixed(1) + "%"; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight }
                }
            }
        }

        Divider {}
        Mono { text: root.info[2] || ""; color: Theme.dim }
    }
}
