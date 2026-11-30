pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Single source of truth for every setting. Lives in ~/.config/fathom/config.json,
// is written back on any change, and re-read when the file is edited by hand.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("FATHOM_CONFIG_DIR")
        || ((Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/fathom")
    readonly property string path: dir + "/config.json"
    // Set by `fathom try`: never lock at startup, never take over anything permanent.
    readonly property bool tryMode: Quickshell.env("FATHOM_TRY") === "1"
    // Optional: only draw on this output (handy for testing on a second monitor).
    readonly property string onlyOutput: Quickshell.env("FATHOM_OUTPUT")
    property bool ready: false

    property alias appearance: adapter.appearance
    property alias bar: adapter.bar
    property alias workspaces: adapter.workspaces
    property alias launcher: adapter.launcher
    property alias notifications: adapter.notifications
    property alias general: adapter.general
    property alias windows: adapter.windows
    property alias clipboard: adapter.clipboard
    property alias keybinds: adapter.keybinds
    property alias wallpaper: adapter.wallpaper
    property alias visualizer: adapter.visualizer
    property alias lockScreen: adapter.lock
    property alias capture: adapter.capture
    property alias weather: adapter.weather
    property alias apps: adapter.apps
    property alias graphs: adapter.graphs

    function wallpaperFor(output) { return wallpaper.monitors[output] || wallpaper.source; }
    function setWallpaper(output, src) {
        wallpaper.enabled = true;       // choosing one means you want to see it
        if (!output) { wallpaper.source = src; wallpaper.monitors = ({}); return; }
        const m = Object.assign({}, wallpaper.monitors);
        m[output] = src;
        wallpaper.monitors = m;
    }
    // Pristine copy for "reset to default" (never written).
    readonly property ConfigSchema defaults: ConfigSchema {}

    // Saved shortcuts over the defaults, so shortcuts added in newer versions reach older configs
    // (a shortcut the user cleared is saved as "" and stays cleared).
    readonly property var keys: Object.assign({}, defaults.keybinds.keys, keybinds.keys)
    function defaultOf(section, key) { return defaults[section][key]; }
    function isDefault(section, key) {
        const a = adapter[section][key], b = defaults[section][key];
        return JSON.stringify(a) === JSON.stringify(b);
    }
    function reset(section, key) {
        const v = defaults[section][key];
        adapter[section][key] = (v !== null && typeof v === "object") ? JSON.parse(JSON.stringify(v)) : v;
    }

    readonly property var actions: [
        { id: "launcher", title: "Launcher", args: ["launcher"] },
        { id: "clipboard", title: "Clipboard history", args: ["clipboard"] },
        { id: "power", title: "Power menu", args: ["power"] },
        { id: "lock", title: "Lock screen", args: ["lock"] },
        { id: "notifications", title: "Notification center", args: ["notifications"] },
        { id: "quicksettings", title: "Quick settings", args: ["panel", "quicksettings"] },
        { id: "settings", title: "Settings", args: ["settings"] },
        { id: "dnd", title: "Do not disturb", args: ["dnd"] },
        { id: "system", title: "System monitor", args: ["panel", "system"] },
        { id: "media", title: "Media controls", args: ["panel", "media"] },
        { id: "shotRegion", title: "Screenshot a region", args: ["screenshot", "region"] },
        { id: "shotScreen", title: "Screenshot the screen", args: ["screenshot", "screen"] },
        { id: "shotWindow", title: "Screenshot the window", args: ["screenshot", "window"] },
        { id: "capture", title: "Capture popup", args: ["screenshot", "panel"] }
    ]

    // Bar layout for one output: global layout with that output's overrides on top.
    function barFor(output) {
        const o = bar.monitors[output] || {};
        return {
            enabled: o.enabled ?? true,
            position: o.position ?? bar.position,
            left: o.left ?? bar.left,
            center: o.center ?? bar.center,
            right: o.right ?? bar.right
        };
    }

    function setMonitor(output, key, value) {
        const m = Object.assign({}, bar.monitors);
        m[output] = Object.assign({}, m[output] || {});
        if (value === undefined) delete m[output][key];
        else m[output][key] = value;
        if (Object.keys(m[output]).length === 0) delete m[output];
        bar.monitors = m;
    }

    function exportTo(file) { Quickshell.execDetached(["cp", path, file]); }
    // Replaces every setting: `values` where it has one, the default otherwise. Set here, key by key,
    // because a key missing from a file keeps its current value when the file loads. The normal save
    // then writes the result; the config as it was is kept as config.json.bak.
    function apply(values) {
        Quickshell.execDetached(["cp", path, path + ".bak"]);
        for (const s in defaults) {
            const d = defaults[s];
            if (s === "objectName" || d === null || typeof d !== "object") continue;
            for (const k in d) {
                if (k === "objectName" || typeof d[k] === "function") continue;
                const v = values?.[s]?.[k] ?? d[k];
                try { adapter[s][k] = (v !== null && typeof v === "object") ? JSON.parse(JSON.stringify(v)) : v; }
                catch (e) { console.warn("config: ignoring " + s + "." + k + ":", e); }
            }
        }
    }
    function importFrom(file) { importer.path = ""; importer.path = file; }
    function resetAll() { apply({}); }
    FileView {
        id: importer
        onLoaded: {
            try { root.apply(JSON.parse(text())); }
            catch (e) { console.warn("config: import failed, nothing changed:", e); }
        }
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        // Our own saves also fire fileChanged; reloading then would clobber edits made
        // since (e.g. three keys set in a row). Only reload for outside edits.
        property real lastSave: 0
        onFileChanged: if (Date.now() - lastSave > 600) reload()
        onAdapterUpdated: saveTimer.restart()
        onSaved: lastSave = Date.now()
        onLoaded: {
            // A file that doesn't parse is ignored by the adapter, and the next save would write
            // the settings in memory over it: keep a copy of what was there.
            try { JSON.parse(text()); }
            catch (e) {
                console.warn("config: " + root.path + " is not valid JSON (" + e + "); kept as config.json.invalid");
                Quickshell.execDetached(["cp", root.path, root.path + ".invalid"]);
            }
            root.ready = true;
        }
        onLoadFailed: err => {
            root.ready = true;
            if (err === FileViewError.FileNotFound) mkdir.running = true;
        }

        ConfigSchema { id: adapter }
    }

    // Coalesce bursts (slider drags, multi-key edits) into one write.
    Timer {
        id: saveTimer
        interval: 120
        onTriggered: { file.lastSave = Date.now(); file.writeAdapter(); }
    }

    Process {
        id: mkdir
        command: ["mkdir", "-p", root.dir]
        onExited: file.writeAdapter()
    }
}
