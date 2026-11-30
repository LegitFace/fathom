pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Hyprland backend for Compositor, through Quickshell's Hyprland IPC. Same shape as Niri.qml.
// Nothing touches the Hyprland singleton unless Hyprland is actually running.
Singleton {
    id: root
    readonly property bool available: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""

    readonly property var workspaces: available ? Hyprland.workspaces.values
        .filter(w => w.id > 0)                              // special workspaces have negative ids
        .map(w => ({ id: w.id, idx: w.id, name: w.name, output: w.monitor?.name ?? "",
                     is_active: w.active, is_focused: w.focused, is_urgent: w.urgent }))
        .sort((a, b) => a.output === b.output ? a.idx - b.idx : (a.output < b.output ? -1 : 1)) : []

    readonly property var windows: {
        if (!available) return {};
        const m = {};
        for (const t of Hyprland.toplevels.values)
            m[t.address] = { id: t.address, title: t.title, app_id: t.lastIpcObject?.class ?? "",
                             workspace_id: t.workspace?.id ?? -1, is_focused: t.activated };
        return m;
    }
    readonly property var focusedWindow: available && Hyprland.activeToplevel ? windows[Hyprland.activeToplevel.address] ?? null : null
    readonly property string focusedOutput: available ? Hyprland.focusedMonitor?.name ?? "" : ""
    property string keyboardLayout: ""

    // Hyprland 0.55+ takes Lua dispatchers (Quickshell wraps them in hl.dispatch(...)); older
    // versions, or a hyprland.conf setup, take the classic dispatcher strings.
    readonly property bool lua: available && Hyprland.usingLua
    function dispatch(luaExpr, classic) { Hyprland.dispatch(lua ? luaExpr : classic); }

    function focusWorkspace(id) { dispatch(`hl.dsp.focus({ workspace = ${id} })`, `workspace ${id}`); }
    function focusWindow(address) { dispatch(`hl.dsp.focus({ window = "address:${address}" })`, `focuswindow address:${address}`); }
    // Through the workspaces that exist on this monitor, like scrolling over the bar should.
    function stepWorkspace(delta) {
        const to = `m${delta > 0 ? "+" : "-"}1`;
        dispatch(`hl.dsp.focus({ workspace = "${to}" })`, `workspace ${to}`);
    }
    // A hyprctl command, not a dispatcher, in every version.
    function nextLayout() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]); }
    function quit() { dispatch("hl.dsp.exit()", "exit"); }

    // Window classes only arrive with a full refresh; titles and focus update on their own.
    Timer { id: refresh; interval: 250; onTriggered: Hyprland.refreshToplevels() }
    Connections {
        target: root.available ? Hyprland : null
        function onRawEvent(e) {
            if (e.name === "activelayout") root.keyboardLayout = e.data.slice(e.data.lastIndexOf(",") + 1);
            else if (e.name === "openwindow" || e.name === "windowtitlev2") refresh.restart();
        }
    }
    Process {
        running: root.available
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const k = JSON.parse(text).keyboards ?? [];
                    root.keyboardLayout = (k.find(x => x.main) ?? k[0])?.active_keymap ?? "";
                } catch (e) {}
            }
        }
    }
    Component.onCompleted: if (available) refresh.start()
}
