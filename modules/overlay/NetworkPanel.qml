import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components

// The network button's own popup: the connection in use (address, gateway, DNS, link speed),
// live throughput, and live latency to the router and to the internet, so spikes show where
// they happen (home network or beyond). Everything runs only while it's open.
// Some loss to the router alone is normal: home routers rate-limit pings to themselves.
Surface {
    id: root
    implicitWidth: 380
    implicitHeight: col.implicitHeight + 44

    readonly property string internetHost: "1.1.1.1"
    readonly property int window: 60                // samples kept for graphs and stats

    // From `ip route` + nmcli, once on open.
    property string iface: ""
    property string kind: ""                        // ethernet | wifi | …
    property string connection: ""
    property string address: ""
    property string gateway: ""
    property string dns: ""
    property string address6: ""
    property int linkMbps: 0

    Process {
        running: true
        command: ["sh", "-c", `
            i=$(ip route show default | awk '{ for (n = 1; n < NF; n++) if ($n == "dev") { print $(n + 1); exit } }')
            [ -n "$i" ] || exit 0
            echo "dev $i"
            echo "speed $(cat /sys/class/net/$i/speed 2>/dev/null)"
            nmcli -t -f GENERAL.TYPE,GENERAL.CONNECTION,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS device show "$i" 2>/dev/null`]
        stdout: StdioCollector {
            onStreamFinished: {
                const dns = [], v6 = [];
                for (const l of text.split("\n")) {
                    if (l.startsWith("dev ")) root.iface = l.slice(4);
                    else if (l.startsWith("speed ")) root.linkMbps = Number(l.slice(6)) || 0;
                    const m = l.match(/^([A-Z0-9.]+)(?:\[\d+\])?:(.*)$/);
                    if (!m) continue;
                    const [, k, v] = m;
                    if (k === "GENERAL.TYPE") root.kind = v;
                    else if (k === "GENERAL.CONNECTION") root.connection = v;
                    else if (k === "IP4.ADDRESS" && !root.address) root.address = v.split("/")[0];
                    else if (k === "IP4.GATEWAY") root.gateway = v;
                    else if (k === "IP4.DNS") dns.push(v);
                    else if (k === "IP6.ADDRESS" && !v.startsWith("fe80")) v6.push(v.split("/")[0]);
                }
                root.dns = dns.join(", ");
                root.address6 = v6[0] ?? "";
            }
        }
    }

    property real rx: 0
    property real tx: 0
    property var rxHistory: []
    property var last: null
    function push(list, v) { const o = list.concat([v]); return o.length > window ? o.slice(o.length - window) : o; }
    function rate(v) {
        const u = ["B/s", "KB/s", "MB/s", "GB/s"];
        let i = 0;
        while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
        return (i === 0 || v >= 100 ? Math.round(v) : v.toFixed(1)) + " " + u[i];
    }
    FileView {
        id: netdev
        path: "/proc/net/dev"
        onLoaded: {
            const l = text().split("\n").find(x => x.trim().startsWith(root.iface + ":"));
            if (!l) return;
            const f = l.split(":")[1].trim().split(/\s+/).map(Number), now = Date.now();
            if (root.last && now > root.last.now) {
                const s = (now - root.last.now) / 1000;
                root.rx = Math.max(0, (f[0] - root.last.rx) / s);
                root.tx = Math.max(0, (f[8] - root.last.tx) / s);
                root.rxHistory = root.push(root.rxHistory, root.rx);
            }
            root.last = { rx: f[0], tx: f[8], now };
        }
    }

    // Latency: one ping per second to each target; a timeout counts as loss (null).
    component Pinger: QtObject {
        id: p
        property string host
        property var samples: []                     // ms, or null for a lost packet
        readonly property var got: samples.filter(v => v !== null)
        readonly property real now: samples.length && samples[samples.length - 1] !== null ? samples[samples.length - 1] : -1
        readonly property real avg: got.length ? got.reduce((a, b) => a + b, 0) / got.length : -1
        // Jitter: mean difference between consecutive replies.
        readonly property real jitter: got.length > 1 ? got.slice(1).reduce((a, v, i) => a + Math.abs(v - got[i]), 0) / (got.length - 1) : -1
        readonly property real loss: samples.length ? 1 - got.length / samples.length : 0
        readonly property var scaled: { const m = Math.max(1, ...got); return samples.map(v => v === null ? 1 : v / m); }
        property Process proc: Process {
            command: ["ping", "-n", "-c", "1", "-W", "1", p.host]
            stdout: StdioCollector {
                onStreamFinished: {
                    const m = text.match(/time=([\d.]+)/);
                    p.samples = root.push(p.samples, m ? Number(m[1]) : null);
                }
            }
        }
        function fire() { if (host && !proc.running) proc.running = true; }
    }
    Pinger { id: toRouter; host: root.gateway }
    Pinger { id: toNet; host: root.internetHost }

    Timer {
        running: true
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (root.iface) netdev.reload(); toRouter.fire(); toNet.fire(); }
    }

    function ms(v) { return v < 0 ? "—" : (v < 10 ? v.toFixed(1) : Math.round(v)) + " ms"; }

    component LatencyRow: ColumnLayout {
        id: lr
        property string title
        property string host
        property var pinger
        Layout.fillWidth: true
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                spacing: 0
                T { text: lr.title; size: 13; weight: Font.DemiBold }
                Mono { text: lr.host }
            }
            Item { Layout.fillWidth: true }     // a nested layout can't stretch itself
            T {
                text: root.ms(lr.pinger.now)
                size: 20
                weight: Font.Bold
                font.letterSpacing: -0.5
                color: lr.pinger.now < 0 ? Theme.danger : Theme.fg
            }
        }
        Sparkline {
            Layout.fillWidth: true
            implicitHeight: 28
            values: lr.pinger.scaled
            capacity: root.window
            color: lr.pinger.loss > 0 ? Theme.danger : Theme.accent
        }
        Mono {
            text: "Avg " + root.ms(lr.pinger.avg) + " · Jitter " + root.ms(lr.pinger.jitter) + " · Loss " + Math.round(lr.pinger.loss * 100) + "%"
            color: lr.pinger.loss > 0 ? Theme.danger : Theme.mute
        }
    }
    component Detail: RowLayout {
        property string key
        property string value
        Layout.fillWidth: true
        visible: value !== ""
        Mono { text: parent.key; Layout.preferredWidth: 78 }
        T { text: parent.value; size: 12.5; Layout.fillWidth: true; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignRight }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 22
        spacing: 18

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Icon { name: Net.icon; size: 22; color: Net.online ? Theme.accent : Theme.dim }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                T { text: root.connection || Net.label; size: 15; weight: Font.Bold; Layout.fillWidth: true; elide: Text.ElideRight }
                Mono {
                    text: [root.kind === "ethernet" ? "Ethernet" : root.kind === "wifi" ? "Wi-Fi" : root.kind, root.iface,
                           root.linkMbps > 0 ? (root.linkMbps >= 1000 ? root.linkMbps / 1000 + " Gb/s" : root.linkMbps + " Mb/s") : "",
                           Net.limited ? "Limited" : ""].filter(x => x).join(" · ")
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                T { text: "↓ " + root.rate(root.rx); size: 20; weight: Font.Bold; font.letterSpacing: -0.5; Layout.fillWidth: true }
                T { text: "↑ " + root.rate(root.tx); size: 14; color: Theme.mute }
            }
            Sparkline {
                Layout.fillWidth: true
                implicitHeight: 34
                values: { const m = Math.max(1, ...root.rxHistory); return root.rxHistory.map(v => v / m); }
                capacity: root.window
                color: Theme.accent2
            }
        }

        Divider {}
        LatencyRow { title: "Router"; host: root.gateway || "No gateway"; pinger: toRouter; visible: root.gateway !== "" }
        LatencyRow { title: "Internet"; host: root.internetHost; pinger: toNet }

        Divider {}
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 7
            Detail { key: "Address"; value: root.address }
            Detail { key: "Gateway"; value: root.gateway }
            Detail { key: "DNS"; value: root.dns }
            Detail { key: "IPv6"; value: root.address6 }
        }
    }
}
