pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property bool locked: false
    property bool lockPreview: false      // lock UI in a normal layer, to test the password flow safely
    property bool canHibernate: false
    property bool caffeine: false         // idle inhibitor
    property bool nightLight: false
    property string nightLightTool: ""
    property string detectedTerminal: ""
    // Settings → Launcher → Terminal, or the first one installed ($TERMINAL first).
    readonly property string terminal: Config.general.terminal || detectedTerminal || "xterm"

    // Launch something for the user. The shell may run with a preloaded allocator
    // (bin/fathom); apps must not inherit it.
    function spawn(cmd, cwd) {
        Quickshell.execDetached(["env", "-u", "LD_PRELOAD", "-u", "MALLOC_CONF"].concat(cwd ? ["-C", cwd] : [], cmd));
    }

    // The real lock is a separate process (see modules/lock/Lock.qml for why).
    // --no-duplicate: asking again while locked does nothing.
    function lock() { Quickshell.execDetached(["qs", "--no-duplicate", "-p", Quickshell.shellDir + "/lock.qml"]); }
    function logout() { Compositor.quit(); }
    // Give the lock process a moment to take the screen before the machine sleeps.
    function suspend() { sleepAfterLock("suspend"); }
    function hibernate() { sleepAfterLock("hibernate"); }
    function sleepAfterLock(how) {
        if (!Config.general.lockBeforeSuspend) { Quickshell.execDetached(["systemctl", how]); return; }
        lock();
        sleepTimer.how = how;
        sleepTimer.restart();
    }
    Timer { id: sleepTimer; property string how; interval: 1500; onTriggered: Quickshell.execDetached(["systemctl", how]) }
    function reboot() { Quickshell.execDetached(["systemctl", "reboot"]); }
    function poweroff() { Quickshell.execDetached(["systemctl", "poweroff"]); }

    Process {
        running: true
        command: ["sh", "-c", "busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager CanHibernate 2>/dev/null; for t in wlsunset gammastep hyprsunset; do command -v $t >/dev/null && { echo tool $t; break; }; done; for t in \"$TERMINAL\" foot kitty alacritty ghostty wezterm konsole gnome-terminal xterm; do [ -n \"$t\" ] && command -v \"$t\" >/dev/null && { echo term $t; break; }; done"]
        stdout: SplitParser {
            onRead: l => {
                if (l.startsWith("s ")) root.canHibernate = l.indexOf('"yes"') !== -1;
                else if (l.startsWith("tool ")) root.nightLightTool = l.slice(5);
                else if (l.startsWith("term ")) root.detectedTerminal = l.slice(5);
            }
        }
    }

    // Night light needs a gamma tool; Wayland gives shells no direct gamma control.
    Process {
        running: root.nightLight && root.nightLightTool !== ""
        command: {
            const t = Config.general.nightLightTemp;
            if (root.nightLightTool === "wlsunset") return ["wlsunset", "-T", String(Number(t) + 1), "-t", t];
            if (root.nightLightTool === "gammastep") return ["gammastep", "-O", t];
            return ["hyprsunset", "-t", t];
        }
    }
}
