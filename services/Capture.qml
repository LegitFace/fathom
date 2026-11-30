pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Screenshots. Region uses Fathom's own selector (modules/capture/Selector.qml: frozen frame,
// crosshair, dimensions, magnifier) over frames saved by bin/grab.qml, a separate short-lived
// process. Screen and window use niri's own capture on niri, and bin/grab.qml elsewhere.
// Every shot is saved, optionally copied, and offered in a preview card.
Singleton {
    id: root

    readonly property var c: Config.capture
    readonly property string folder: c.folder.replace(/^~/, Quickshell.env("HOME"))
    property bool selecting: false          // the region selector is up
    // The selector's windows exist from the first region shot on, and are only hidden between shots.
    property bool selectorAlive: false
    // Frozen frames for the selector: output name -> image url, set while selecting. Captured out of
    // process (bin/grab.qml) because capturing inside the shell crashed Qt's Wayland client.
    property var frames: ({})
    readonly property string grabDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/fathom-grab"
    Process {
        id: grab
        command: ["sh", "-c", 'mkdir -p "$1" && rm -f "$1"/*.bmp && exec qs -p "$2"', "sh", root.grabDir, Quickshell.shellDir + "/bin/grab.qml"]
        environment: ({ DIR: root.grabDir, POINTER: root.c.pointer ? "1" : "0" })
        onExited: {
            const stamp = Date.now(), out = {};
            for (const s of Quickshell.screens) out[s.name] = "file://" + root.grabDir + "/" + s.name + ".bmp?" + stamp;
            root.frames = out;
            root.selectorAlive = true;
            root.selecting = true;
        }
    }
    // Frames live in RAM (XDG_RUNTIME_DIR): dropped as soon as the selection ends.
    onSelectingChanged: if (!selecting && !grab.running) { frames = {}; Quickshell.execDetached(["rm", "-rf", grabDir]); }
    property int countdown: 0               // seconds left before a delayed shot
    property list<string> recent: []       // newest first, this session
    property string last: ""                // drives the preview card
    signal shot(string path)

    function nextPath() {
        return folder + "/" + Qt.formatDateTime(new Date(), c.name) + ".png";
    }

    // mode: region | screen | window. delay: seconds (defaults to the configured one).
    function take(mode, delay) {
        const popup = Shell.panel !== "";
        Shell.close();
        pending = mode;
        countdown = Math.max(0, delay ?? c.delay);
        // Let a closing popup fade first, so it isn't in the shot.
        tick.interval = countdown > 0 ? 1000 : popup ? 350 : 1;
        tick.restart();
    }
    property string pending: ""
    Timer {
        id: tick
        onTriggered: {
            if (root.countdown > 1) { root.countdown--; restart(); return; }
            root.countdown = 0;
            root.fire(root.pending);
        }
    }
    function fire(mode) {
        mkdir.running = true;
        if (mode === "region") {
            if (!grab.running && !selecting) grab.running = true;
            return;
        }
        const path = nextPath();
        oneShot.path = path;
        if (Compositor.name === "niri") {
            const action = mode === "window" ? "screenshot-window" : "screenshot-screen";
            oneShot.command = ["niri", "msg", "action", action, "--write-to-disk", "true", "--show-pointer", String(c.pointer), "--path", path];
            oneShot.running = true;
        } else if (mode === "window") {
            winInfo.running = true;
        } else {
            grabOne(Compositor.focusedOutput, "");
        }
    }
    function grabOne(output, crop) {
        oneShot.command = ["env", "ONLY=" + output, "FILE=" + oneShot.path, "CROP=" + crop, "POINTER=" + (c.pointer ? "1" : "0"),
                        "qs", "-p", Quickshell.shellDir + "/bin/grab.qml"];
        oneShot.running = true;
    }
    // Hyprland: the focused window's rectangle, relative to its monitor.
    Process {
        id: winInfo
        command: ["sh", "-c", "hyprctl -j activewindow; printf '\\n---\\n'; hyprctl -j monitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const [a, m] = text.split("\n---\n").map(x => JSON.parse(x));
                    const mon = m.find(x => x.id === a.monitor);
                    root.grabOne(mon.name, [a.at[0] - mon.x, a.at[1] - mon.y, a.size[0], a.size[1]].join(","));
                } catch (e) {
                    root.grabOne(Compositor.focusedOutput, "");
                }
            }
        }
    }
    Process {
        id: oneShot
        property string path
        // The file can land a moment after the command returns: wait for it, then hand it on.
        onExited: wait.start()
    }
    Timer {
        id: wait
        property int tries: 0
        interval: 100
        onTriggered: exists.running = true
    }
    Process {
        id: exists
        command: ["test", "-s", oneShot.path]
        onExited: code => {
            if (code === 0) { wait.tries = 0; root.finish(oneShot.path); }
            else if (++wait.tries < 30) wait.start();
            else wait.tries = 0;
        }
    }
    Process { id: mkdir; command: ["mkdir", "-p", root.folder] }

    function finish(path) {
        selecting = false;
        if (!path) return;
        // niri already copies screen/window shots; region shots need it.
        if (c.copy) Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]);
        recent = [path].concat(Array.from(recent).filter(p => p !== path)).slice(0, 12);
        last = path;
        shot(path);
    }
    function cancel() { selecting = false; }

    function copy(path) { Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]); }
    function open(path) { Session.spawn(["xdg-open", path]); }
    function openFolder() { Session.spawn(["xdg-open", folder]); }
    function reveal(path) { Session.spawn(["xdg-open", path.slice(0, path.lastIndexOf("/"))]); }
    function remove(path) {
        Quickshell.execDetached(["rm", "-f", "--", path]);
        recent = Array.from(recent).filter(p => p !== path);
        if (last === path) last = "";
    }
}
