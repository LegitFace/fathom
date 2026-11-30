pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// CPU / RAM from /proc, read in-process (no spawned tools).
// Sampling only runs while something is looking: set `users` via ref()/unref().
Singleton {
    id: root

    property real cpu: 0          // 0..1
    property real mem: 0          // 0..1
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real swap: 0
    property real temp: -1        // °C, -1 when unknown
    property int users: 0
    // Rolling history (0..1), newest last; grows only while something is sampling.
    property var cpuHistory: []
    property var memHistory: []
    function push(list, v) {
        const out = list.concat([v]);
        return out.length > Config.graphs.history ? out.slice(out.length - Config.graphs.history) : out;
    }
    property var lastCpu: null

    function ref() { users++; }
    function unref() { users = Math.max(0, users - 1); }

    function sample() {
        stat.reload();
        meminfo.reload();
        if (thermal.path) thermal.reload();
    }

    Timer {
        running: root.users > 0
        interval: Math.max(500, Config.general.statsInterval * (Config.general.lowResource ? 2 : 1))
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n", 1)[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + f[4];
            const total = f.reduce((a, b) => a + b, 0);
            if (root.lastCpu) {
                const dt = total - root.lastCpu.total;
                if (dt > 0) {
                    root.cpu = 1 - (idle - root.lastCpu.idle) / dt;
                    root.cpuHistory = root.push(root.cpuHistory, root.cpu);
                }
            }
            root.lastCpu = { idle, total };
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const v = {};
            for (const l of text().split("\n")) {
                const m = l.match(/^(\w+):\s+(\d+)/);
                if (m) v[m[1]] = Number(m[2]);
            }
            root.memTotalGb = v.MemTotal / 1048576;
            root.memUsedGb = (v.MemTotal - v.MemAvailable) / 1048576;
            root.mem = (v.MemTotal - v.MemAvailable) / v.MemTotal;
            root.swap = v.SwapTotal ? (v.SwapTotal - v.SwapFree) / v.SwapTotal : 0;
            root.memHistory = root.push(root.memHistory, root.mem);
        }
    }

    // CPU package sensor; hwmon numbering isn't stable, so find it by name once.
    FileView {
        id: thermal
        printErrors: false
        onLoaded: root.temp = Number(text()) / 1000
    }
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/*; do case $(cat $h/name) in k10temp|coretemp|zenpower|cpu_thermal) echo $h/temp1_input; exit;; esac; done; ls /sys/class/thermal/thermal_zone0/temp 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: thermal.path = text.trim() }
    }
}
