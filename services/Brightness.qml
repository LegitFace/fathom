pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Laptop/internal panels via sysfs; writes go through logind so no root or udev rule is needed.
// shortcut: external monitors (DDC/CI) aren't handled; add ddcutil support if wanted.
Singleton {
    id: root

    property string device: ""
    property int max: 0
    property int current: 0
    readonly property bool available: device !== "" && max > 0
    readonly property real value: available ? current / max : 0
    signal changed()

    function set(v) {
        if (!available) return;
        current = Math.round(Math.max(0.01, Math.min(1, v)) * max);
        writer.command = ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
            "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", device, String(current)];
        writer.running = true;
        changed();
    }

    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight | head -1"]
        stdout: StdioCollector { onStreamFinished: root.device = text.trim() }
    }
    FileView {
        path: root.device ? `/sys/class/backlight/${root.device}/max_brightness` : ""
        onLoaded: root.max = Number(text())
    }
    FileView {
        path: root.device ? `/sys/class/backlight/${root.device}/actual_brightness` : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.current = Number(text())
    }
    Process { id: writer }
}
