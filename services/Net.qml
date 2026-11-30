pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var activeWifi: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool online: wired !== null || activeWifi !== null
    readonly property bool limited: Networking.connectivity === NetworkConnectivity.Limited
        || Networking.connectivity === NetworkConnectivity.Portal

    readonly property string label: wired ? "Wired" : activeWifi ? activeWifi.name : (Networking.wifiEnabled ? "Offline" : "Wi-Fi off")
    readonly property string icon: {
        if (wired) return "ethernet-port";
        if (!activeWifi) return "wifi-off";
        const s = activeWifi.signalStrength;
        return s > 0.66 ? "wifi" : s > 0.4 ? "wifi-high" : s > 0.15 ? "wifi-low" : "wifi-zero";
    }
    readonly property var networks: (wifi?.networks.values ?? []).slice()
        .sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength))

    function setWifi(on) { Networking.wifiEnabled = on; }
    function scan(on) { if (wifi) wifi.scannerEnabled = on; }
}
