import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.components

Surface {
    id: root
    implicitWidth: 400
    implicitHeight: col.implicitHeight + 40
    property string page: ""        // "" | wifi | bluetooth | audio

    readonly property var bt: Bluetooth.defaultAdapter

    component Tile: MouseArea {
        id: tile
        property string icon
        property string title
        property string state
        property bool on
        property bool hasPage: false
        signal more()
        property int order: 0
        Layout.fillWidth: true
        implicitHeight: 58
        Rise { index: tile.order }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: tile.on ? Theme.alpha(Theme.accent, 0.12) : tile.containsMouse ? Theme.hover : "transparent"
            border.width: 1
            border.color: tile.on ? Theme.alpha(Theme.accent, 0.5) : Theme.line2
            Behavior on color { CAnim {} }
            Behavior on border.color { CAnim {} }
        }
        Icon { id: ti; name: tile.icon; size: 17; color: tile.on ? Theme.accent : Theme.fg; x: 14; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.left: ti.right
            anchors.leftMargin: 12
            anchors.right: chev.left
            anchors.verticalCenter: parent.verticalCenter
            T { text: tile.title; size: 13; weight: Font.DemiBold; width: parent.width }
            Mono { text: tile.state; size: 9.5; width: parent.width; color: tile.on ? Theme.accent : Theme.mute }
        }
        IconButton {
            id: chev
            visible: tile.hasPage
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            icon: "chevron-right"
            size: 14
            onClicked: tile.more()
        }
    }

    component VolumeRow: RowLayout {
        property string icon
        property real value
        property bool muted
        property bool showValue: true
        signal moved(real v)
        signal mute()
        spacing: 10
        IconButton { icon: parent.icon; tint: parent.muted ? Theme.danger : Theme.fg; onClicked: parent.mute() }
        Slider {
            Layout.fillWidth: true
            value: parent.value
            to: 1
            fillColor: parent.muted ? Theme.dim : Theme.fg
            onMoved: v => parent.moved(v)
        }
        Mono { text: Math.round(parent.value * 100); color: Theme.fg; Layout.preferredWidth: 28; horizontalAlignment: Text.AlignRight; visible: parent.showValue }
    }

    component Header: RowLayout {
        property string title
        Layout.fillWidth: true
        IconButton { icon: "chevron-left"; onClicked: root.page = "" }
        Mono { text: parent.title; color: Theme.fg; Layout.fillWidth: true }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14

        ColumnLayout {
            visible: root.page === ""
            Rise { id: pageFade986; auto: false }
            onVisibleChanged: if (visible) pageFade986.play()
            Layout.fillWidth: true
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Mono { text: "Quick settings"; color: Theme.fg }
                Item { Layout.fillWidth: true }
                IconButton { icon: "settings"; onClicked: Shell.openSettings("") }
                IconButton { icon: "power"; onClicked: Shell.open("power", Shell.screen) }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8
                rowSpacing: 8
                Tile {
                    order: 1
                    icon: Net.icon
                    title: Net.wired ? "Network" : "Wi-Fi"
                    state: Net.label
                    on: Net.online
                    hasPage: Net.wifi !== null
                    onClicked: if (!Net.wired) Net.setWifi(!Networking.wifiEnabled)
                    onMore: root.page = "wifi"
                }
                Tile {
                    order: 2
                    visible: root.bt !== null
                    icon: root.bt?.enabled ? "bluetooth" : "bluetooth-off"
                    title: "Bluetooth"
                    state: !root.bt?.enabled ? "Off" : (Bluetooth.devices.values.filter(d => d.connected).length + " connected")
                    on: root.bt?.enabled ?? false
                    hasPage: true
                    onClicked: root.bt.enabled = !root.bt.enabled
                    onMore: root.page = "bluetooth"
                }
                Tile {
                    order: 3
                    icon: Config.notifications.dnd ? "bell-off" : "bell"
                    title: "Do not disturb"
                    state: Config.notifications.dnd ? "On" : "Off"
                    on: Config.notifications.dnd
                    onClicked: Notifs.toggleDnd()
                }
                Tile {
                    order: 4
                    icon: "zap"
                    title: "Stay awake"
                    state: Session.caffeine ? "Idle blocked" : "Off"
                    on: Session.caffeine
                    onClicked: Session.caffeine = !Session.caffeine
                }
                Tile {
                    order: 5
                    visible: Session.nightLightTool !== ""
                    icon: "moon-star"
                    title: "Night light"
                    state: Session.nightLight ? Config.general.nightLightTemp + "K" : "Off"
                    on: Session.nightLight
                    onClicked: Session.nightLight = !Session.nightLight
                }
                Tile {
                    order: 6
                    icon: Theme.light ? "sun" : "moon"
                    title: "Appearance"
                    state: Config.appearance.mode
                    on: false
                    onClicked: Config.appearance.mode = Config.appearance.mode === "dark" ? "light" : Config.appearance.mode === "light" ? "auto" : "dark"
                }
            }

            SectionLabel { no: "01"; text: "Sound"; Layout.fillWidth: true; Layout.topMargin: 4 }
            VolumeRow {
                Layout.fillWidth: true
                icon: Audio.icon(Audio.volume, Audio.muted)
                value: Audio.volume
                muted: Audio.muted
                onMoved: v => Audio.setVolume(v)
                onMute: Audio.toggleMute()
            }
            VolumeRow {
                Layout.fillWidth: true
                visible: Audio.source !== null
                icon: Audio.micMuted ? "mic-off" : "mic"
                value: Audio.micVolume
                muted: Audio.micMuted
                onMoved: v => Audio.setMicVolume(v)
                onMute: Audio.toggleMicMute()
            }
            ListRow {
                Layout.fillWidth: true
                implicitHeight: 38
                lineBelow: false
                onClicked: root.page = "audio"
                Icon { id: hp; name: "headphones"; size: 15; color: Theme.mute; x: 6; anchors.verticalCenter: parent.verticalCenter }
                T { anchors.left: hp.right; anchors.leftMargin: 12; anchors.right: arr.left; anchors.verticalCenter: parent.verticalCenter; text: Audio.nodeName(Audio.sink); color: Theme.mute }
                Icon { id: arr; name: "chevron-right"; size: 14; color: Theme.mute; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter }
            }

            SectionLabel { visible: Brightness.available; no: "02"; text: "Display"; Layout.fillWidth: true }
            VolumeRow {
                visible: Brightness.available
                Layout.fillWidth: true
                icon: "sun"
                value: Brightness.value
                onMoved: v => Brightness.set(v)
            }

            SectionLabel { visible: UPower.displayDevice.isLaptopBattery; no: "03"; text: "Battery"; Layout.fillWidth: true }
            RowLayout {
                visible: UPower.displayDevice.isLaptopBattery
                Layout.fillWidth: true
                readonly property var d: UPower.displayDevice
                T { text: Math.round(parent.d.percentage * 100) + "%"; size: 22; weight: Font.Bold; font.letterSpacing: -1 }
                Mono {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: {
                        const d = parent.d;
                        const t = d.state === UPowerDeviceState.Charging ? d.timeToFull : d.timeToEmpty;
                        const s = UPowerDeviceState.toString(d.state);
                        return t > 0 ? `${s} · ${Math.floor(t / 3600)}h ${Math.floor(t % 3600 / 60)}m` : s;
                    }
                }
            }

            SectionLabel { no: "04"; text: "Capture"; Layout.fillWidth: true }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                PillButton { Layout.fillWidth: true; icon: "square-dashed-mouse-pointer"; text: "Region"; onClicked: Capture.take("region") }
                PillButton { Layout.fillWidth: true; icon: "monitor"; text: "Screen"; onClicked: Capture.take("screen") }
                PillButton { Layout.fillWidth: true; icon: "app-window"; text: "Window"; onClicked: Capture.take("window") }
            }
        }

        ColumnLayout {
            visible: root.page === "wifi"
            Rise { id: pageFade267; auto: false }
            Layout.fillWidth: true
            spacing: 10
            onVisibleChanged: { Net.scan(visible); if (visible) pageFade267.play(); }
            Header { title: "Wi-Fi" }
            RowLayout {
                Layout.fillWidth: true
                T { text: "Wi-Fi"; Layout.fillWidth: true }
                Toggle { checked: Networking.wifiEnabled; onToggled: v => Net.setWifi(v) }
            }
            Divider {}
            Repeater {
                model: Net.networks.slice(0, 10)
                ColumnLayout {
                    id: netRow
                    required property var modelData
                    property bool asking: false
                    Layout.fillWidth: true
                    spacing: 6
                    readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
                    ListRow {
                        Layout.fillWidth: true
                        implicitHeight: 42
                        selected: netRow.modelData.connected
                        accent: Theme.accent2
                        onClicked: {
                            const n = netRow.modelData;
                            if (n.connected) n.disconnect();
                            else if (n.known || !netRow.secured) n.connect();
                            else netRow.asking = !netRow.asking;
                        }
                        Icon { id: wi; name: netRow.modelData.signalStrength > 0.66 ? "wifi" : netRow.modelData.signalStrength > 0.4 ? "wifi-high" : "wifi-low"; size: 15; x: 6; anchors.verticalCenter: parent.verticalCenter }
                        T { anchors.left: wi.right; anchors.leftMargin: 12; anchors.right: st.left; anchors.verticalCenter: parent.verticalCenter; text: netRow.modelData.name }
                        Mono {
                            id: st
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: netRow.modelData.stateChanging ? "…" : netRow.modelData.connected ? "Connected" : netRow.secured ? (netRow.modelData.known ? "Saved" : "Secured") : "Open"
                            color: netRow.modelData.connected ? Theme.accent2 : Theme.dim
                        }
                    }
                    Field {
                        visible: netRow.asking
                        Layout.fillWidth: true
                        placeholder: "Password"
                        icon: "lock"
                        input.echoMode: TextInput.Password
                        onVisibleChanged: if (visible) input.forceActiveFocus()
                        onAccepted: { netRow.modelData.connectWithPsk(text); netRow.asking = false; }
                    }
                }
            }
            T { visible: Net.networks.length === 0; text: Networking.wifiEnabled ? "Scanning…" : "Wi-Fi is off"; color: Theme.dim }
        }

        ColumnLayout {
            visible: root.page === "bluetooth"
            Rise { id: pageFade427; auto: false }
            Layout.fillWidth: true
            spacing: 10
            onVisibleChanged: {
                if (root.bt && root.bt.enabled) root.bt.discovering = visible;
                if (visible) pageFade427.play();
            }
            Header { title: "Bluetooth" }
            RowLayout {
                Layout.fillWidth: true
                T { text: root.bt?.name ?? "Bluetooth"; Layout.fillWidth: true }
                Mono { visible: root.bt?.discovering ?? false; text: "Scanning"; color: Theme.accent2 }
                Toggle { checked: root.bt?.enabled ?? false; onToggled: v => root.bt.enabled = v }
            }
            Divider {}
            Repeater {
                model: Bluetooth.devices.values.slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)).slice(0, 12)
                ListRow {
                    id: btRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 42
                    selected: modelData.connected
                    accent: Theme.accent2
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair()
                    Icon { id: bi; name: btRow.modelData.connected ? "bluetooth-connected" : "bluetooth"; size: 15; x: 6; anchors.verticalCenter: parent.verticalCenter }
                    T { anchors.left: bi.right; anchors.leftMargin: 12; anchors.right: bs.left; anchors.verticalCenter: parent.verticalCenter; text: btRow.modelData.name || btRow.modelData.address }
                    Mono {
                        id: bs
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property var d: btRow.modelData
                        text: d.pairing ? "Pairing…" : d.state === BluetoothDeviceState.Connecting ? "…" : d.connected ? (d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "Connected") : d.paired ? "Paired" : "New"
                        color: d.connected ? Theme.accent2 : Theme.dim
                    }
                }
            }
            T { visible: Bluetooth.devices.values.length === 0; text: root.bt?.enabled ? "No devices yet" : "Bluetooth is off"; color: Theme.dim }
        }

        ColumnLayout {
            visible: root.page === "audio"
            Rise { id: pageFade861; auto: false }
            onVisibleChanged: if (visible) pageFade861.play()
            Layout.fillWidth: true
            spacing: 8
            Header { title: "Audio devices" }
            SectionLabel { text: "Output"; Layout.fillWidth: true }
            Repeater {
                model: Audio.sinks
                ListRow {
                    id: sinkRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 40
                    selected: modelData === Audio.sink
                    onClicked: Audio.setSink(modelData)
                    Icon { id: si; name: sinkRow.selected ? "check" : "speaker"; size: 14; x: 6; color: sinkRow.selected ? Theme.accent : Theme.mute; anchors.verticalCenter: parent.verticalCenter }
                    T { anchors.left: si.right; anchors.leftMargin: 12; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Audio.nodeName(sinkRow.modelData) }
                }
            }
            SectionLabel { text: "Input"; Layout.fillWidth: true; Layout.topMargin: 8 }
            Repeater {
                model: Audio.sources
                ListRow {
                    id: srcRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 40
                    selected: modelData === Audio.source
                    onClicked: Audio.setSource(modelData)
                    Icon { id: mi; name: srcRow.selected ? "check" : "mic"; size: 14; x: 6; color: srcRow.selected ? Theme.accent : Theme.mute; anchors.verticalCenter: parent.verticalCenter }
                    T { anchors.left: mi.right; anchors.leftMargin: 12; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Audio.nodeName(srcRow.modelData) }
                }
            }
            SectionLabel { visible: Audio.streams.length > 0; text: "Apps"; Layout.fillWidth: true; Layout.topMargin: 8 }
            Repeater {
                model: Audio.streams
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 0
                    Mono { text: modelData.properties["application.name"] ?? Audio.nodeName(modelData); Layout.leftMargin: 4 }
                    VolumeRow {
                        Layout.fillWidth: true
                        icon: Audio.icon(modelData.audio.volume, modelData.audio.muted)
                        value: modelData.audio.volume
                        muted: modelData.audio.muted
                        onMoved: v => modelData.audio.volume = v
                        onMute: modelData.audio.muted = !modelData.audio.muted
                    }
                }
            }
        }
    }

}
