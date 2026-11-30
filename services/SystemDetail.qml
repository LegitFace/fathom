pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The system panel's extra detail: per-thread load, clock, GPU, network, disk and the busiest
// processes. Sampled only while the panel is open (ref()/unref()), apart from SystemStats, which
// the bar reads all the time. Everything comes from /proc and /sys, except the disk usage (df)
// and the process list (top).
Singleton {
    id: root

    property int users: 0
    function ref() { users++; }
    function unref() { users = Math.max(0, users - 1); }

    function push(list, v) {
        const out = list.concat([v]);
        return out.length > Config.graphs.history ? out.slice(out.length - Config.graphs.history) : out;
    }
    // Byte counts and rates, short, in 1024 steps like df -h: 512 B, 1.2 MB, 931 GB.
    function bytes(v) {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
        return (i === 0 || v >= 100 ? Math.round(v) : v.toFixed(1)) + " " + u[i];
    }
    function rate(v) { return bytes(v) + "/s"; }
    function duration(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + m + "m" : m + "m";
    }

    property string cpuModel: ""
    property var cores: []              // 0..1 per thread
    property real ghz: 0                // average current clock
    property var load: [0, 0, 0]
    property real uptime: 0             // seconds

    // GPU: the one with the most VRAM (the discrete card, on hybrid systems)
    property string gpuDir: ""          // /sys/class/drm/cardN/device
    property string gpuHwmon: ""
    readonly property bool hasGpu: gpuDir !== ""
    property real gpu: 0                // 0..1
    property var gpuHistory: []
    property real gpuTemp: -1
    property real gpuWatts: -1
    property real vramUsed: 0           // bytes
    property real vramTotal: 0

    // Network (every interface but lo), bytes/s; histories scaled to their own peak.
    property real rx: 0
    property real tx: 0
    property var rxHistory: []
    readonly property var rxScaled: { const m = Math.max(1, ...rxHistory); return rxHistory.map(v => v / m); }

    // The disk holding /
    property string disk: ""            // e.g. nvme1n1
    property real diskUsed: 0
    property real diskSize: 0
    property real readRate: 0
    property real writeRate: 0

    property var procs: []              // [{ name, cpu (0..1 of the whole machine), mem (0..1) }]

    property var prev: ({})             // last counters, for rates

    Timer {
        running: root.users > 0
        interval: Math.max(1000, Config.general.statsInterval)
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
    onUsersChanged: if (users > 0 && !found.ran) found.running = true

    function sample() {
        stat.reload(); cpuinfo.reload(); loadavg.reload(); uptimeF.reload(); netdev.reload();
        if (disk) diskstats.reload();
        if (hasGpu) { busy.reload(); vram.reload(); }
        if (gpuHwmon) { gtemp.reload(); gpower.reload(); }
        df.running = true;
        top.running = true;
    }
    function delta(key, value, now) {
        const p = prev[key];
        prev[key] = { value, now };
        return p && now > p.now ? (value - p.value) / ((now - p.now) / 1000) : 0;
    }

    // One-time discovery: CPU model, the GPU, the root disk.
    Process {
        id: found
        property bool ran: false
        command: ["sh", "-c", `
            grep -m1 'model name' /proc/cpuinfo | cut -d: -f2-
            best=; max=0
            for c in /sys/class/drm/card*/device; do
                t=$(cat "$c/mem_info_vram_total" 2>/dev/null) || continue
                [ "$t" -gt "$max" ] && { max=$t; best=$c; }
            done
            echo "$best"
            [ -n "$best" ] && ls -d "$best"/hwmon/hwmon* 2>/dev/null | head -1 || echo
            src=$(findmnt -no SOURCE / | sed 's/\\[.*//')
            lsblk -no PKNAME "$src" 2>/dev/null | head -1 | grep . || basename "$src"`]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                root.cpuModel = (l[0] || "").replace(/\((R|TM)\)/g, "").replace(/\s+\d+-Core Processor$/, "").replace(/\s+CPU @.*$/, "").trim();
                root.gpuDir = (l[1] || "").trim();
                root.gpuHwmon = (l[2] || "").trim();
                root.disk = (l[3] || "").trim();
                if (root.gpuDir) vtotal.reload();
            }
        }
        onExited: ran = true
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const now = Date.now(), out = [];
            for (const l of text().split("\n")) {
                const m = l.match(/^cpu(\d+)\s+(.*)/);
                if (!m) continue;
                const f = m[2].trim().split(/\s+/).map(Number);
                const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0);
                const p = root.prev["core" + m[1]];
                root.prev["core" + m[1]] = { idle, total };
                out.push(p && total > p.total ? 1 - (idle - p.idle) / (total - p.total) : 0);
            }
            root.cores = out;
        }
    }
    FileView {
        id: cpuinfo
        path: "/proc/cpuinfo"
        onLoaded: {
            const mhz = text().split("\n").filter(l => l.startsWith("cpu MHz")).map(l => Number(l.split(":")[1]));
            root.ghz = mhz.length ? mhz.reduce((a, b) => a + b, 0) / mhz.length / 1000 : 0;
        }
    }
    FileView { id: loadavg; path: "/proc/loadavg"; onLoaded: root.load = text().split(" ").slice(0, 3).map(Number) }
    FileView { id: uptimeF; path: "/proc/uptime"; onLoaded: root.uptime = Number(text().split(" ")[0]) }
    FileView {
        id: netdev
        path: "/proc/net/dev"
        onLoaded: {
            let r = 0, t = 0;
            for (const l of text().split("\n").slice(2)) {
                const m = l.trim().match(/^([^:]+):\s*(.*)/);
                if (!m || m[1] === "lo") continue;
                const f = m[2].split(/\s+/).map(Number);
                r += f[0]; t += f[8];
            }
            const now = Date.now();
            root.rx = Math.max(0, root.delta("rx", r, now));
            root.tx = Math.max(0, root.delta("tx", t, now));
            root.rxHistory = root.push(root.rxHistory, root.rx);
        }
    }
    FileView {
        id: diskstats
        path: "/proc/diskstats"
        onLoaded: {
            const l = text().split("\n").find(x => x.trim().split(/\s+/)[2] === root.disk);
            if (!l) return;
            const f = l.trim().split(/\s+/).map(Number), now = Date.now();
            // sectors read (5) and written (9) are 512-byte units
            root.readRate = Math.max(0, root.delta("rd", f[5] * 512, now));
            root.writeRate = Math.max(0, root.delta("wr", f[9] * 512, now));
        }
    }
    FileView {
        id: busy
        path: root.gpuDir ? root.gpuDir + "/gpu_busy_percent" : ""
        printErrors: false
        onLoaded: { root.gpu = Number(text()) / 100; root.gpuHistory = root.push(root.gpuHistory, root.gpu); }
    }
    FileView { id: vram; path: root.gpuDir ? root.gpuDir + "/mem_info_vram_used" : ""; printErrors: false; onLoaded: root.vramUsed = Number(text()) }
    FileView { id: vtotal; path: root.gpuDir ? root.gpuDir + "/mem_info_vram_total" : ""; printErrors: false; onLoaded: root.vramTotal = Number(text()) }
    FileView { id: gtemp; path: root.gpuHwmon ? root.gpuHwmon + "/temp1_input" : ""; printErrors: false; onLoaded: root.gpuTemp = Number(text()) / 1000 }
    FileView {
        id: gpower
        // Newer drivers report power1_input, older ones power1_average (µW).
        path: root.gpuHwmon ? root.gpuHwmon + "/power1_average" : ""
        printErrors: false
        onLoaded: root.gpuWatts = Number(text()) / 1e6
        onLoadFailed: if (path.endsWith("average")) { path = root.gpuHwmon + "/power1_input"; reload(); }
    }

    Process {
        id: df
        command: ["df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n")[1]?.trim().split(/\s+/).map(Number);
                if (f) { root.diskSize = f[0]; root.diskUsed = f[1]; }
            }
        }
    }
    // Two passes: top's first one reports since-boot averages, the second the last half second.
    Process {
        id: top
        command: ["top", "-b", "-n", "2", "-d", "0.5", "-o", "%CPU", "-w", "512"]
        stdout: StdioCollector {
            onStreamFinished: {
                const blocks = text.split(/^top - /m), last = blocks[blocks.length - 1].split("\n");
                const head = last.findIndex(l => /^\s*PID\s/.test(l));
                if (head < 0) return;
                const n = Math.max(1, root.cores.length), out = [];
                for (const l of last.slice(head + 1)) {
                    const f = l.trim().split(/\s+/);
                    if (f.length < 12) continue;
                    const name = f.slice(11).join(" ");
                    if (name === "top") continue;
                    out.push({ name, cpu: Number(f[8]) / 100 / n, mem: Number(f[9]) / 100 });
                    if (out.length === 5) break;
                }
                root.procs = out;
            }
        }
    }
}
