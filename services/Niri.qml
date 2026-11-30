pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// niri backend for Compositor: state from its event stream (one long-lived socket, no polling).
Singleton {
    id: root

    readonly property string socketPath: Quickshell.env("NIRI_SOCKET")
    readonly property bool available: socketPath !== ""

    property var workspaces: []          // sorted by output then idx
    property var windows: ({})           // id -> window
    property var focusedWindow: null
    property string focusedOutput: ""
    property bool overviewOpen: false
    property string keyboardLayout: ""

    function workspacesOn(output) {
        return workspaces.filter(w => w.output === output);
    }
    function windowsOn(wsId) {
        return Object.values(windows).filter(w => w.workspace_id === wsId);
    }

    function action(name, args) {
        const a = {};
        a[name] = args || {};
        send({ Action: a });
    }
    function focusWorkspace(id) { action("FocusWorkspace", { reference: { Id: id } }); }
    function focusWindow(id) { action("FocusWindow", { id: id }); }
    function closeWindow(id) { action("CloseWindow", { id: id }); }
    function quit() { action("Quit", { skip_confirmation: true }); }
    function stepWorkspace(delta) { action(delta < 0 ? "FocusWorkspaceUp" : "FocusWorkspaceDown", {}); }
    function nextLayout() { action("SwitchLayout", { layout: "Next" }); }

    property var queue: []
    function send(obj) {
        if (!available) return;
        queue.push(JSON.stringify(obj));
        if (cmd.connected) flush();
        else cmd.connected = true;
    }
    function flush() {
        for (const q of queue) cmd.write(q + "\n");
        queue = [];
        cmd.flush();
    }

    function setWorkspaces(list) {
        workspaces = list.sort((a, b) => a.output === b.output ? a.idx - b.idx : (a.output < b.output ? -1 : 1));
        const f = list.find(w => w.is_focused);
        if (f) focusedOutput = f.output;
    }
    function updateFocused() {
        focusedWindow = Object.values(windows).find(w => w.is_focused) || null;
    }

    function handle(ev) {
        if (ev.WorkspacesChanged) {
            setWorkspaces(ev.WorkspacesChanged.workspaces);
        } else if (ev.WorkspaceActivated) {
            const e = ev.WorkspaceActivated;
            const target = workspaces.find(w => w.id === e.id);
            if (!target) return;
            setWorkspaces(workspaces.map(w => {
                const c = Object.assign({}, w);
                if (w.output === target.output) c.is_active = w.id === e.id;
                if (e.focused) c.is_focused = w.id === e.id;
                return c;
            }));
        } else if (ev.WorkspaceActiveWindowChanged) {
            const e = ev.WorkspaceActiveWindowChanged;
            setWorkspaces(workspaces.map(w => w.id === e.workspace_id ? Object.assign({}, w, { active_window_id: e.active_window_id }) : w));
        } else if (ev.WorkspaceUrgencyChanged) {
            const e = ev.WorkspaceUrgencyChanged;
            setWorkspaces(workspaces.map(w => w.id === e.id ? Object.assign({}, w, { is_urgent: e.urgent }) : w));
        } else if (ev.WindowsChanged) {
            const m = {};
            for (const w of ev.WindowsChanged.windows) m[w.id] = w;
            windows = m;
            updateFocused();
        } else if (ev.WindowOpenedOrChanged) {
            const w = ev.WindowOpenedOrChanged.window;
            const m = Object.assign({}, windows);
            if (w.is_focused) for (const k in m) if (m[k].is_focused) m[k] = Object.assign({}, m[k], { is_focused: false });
            m[w.id] = w;
            windows = m;
            updateFocused();
        } else if (ev.WindowClosed) {
            const m = Object.assign({}, windows);
            delete m[ev.WindowClosed.id];
            windows = m;
            updateFocused();
        } else if (ev.WindowFocusChanged) {
            const id = ev.WindowFocusChanged.id;
            const m = {};
            for (const k in windows) {
                const w = windows[k];
                m[k] = w.is_focused === (w.id === id) ? w : Object.assign({}, w, { is_focused: w.id === id });
            }
            windows = m;
            updateFocused();
        } else if (ev.WindowUrgencyChanged) {
            const e = ev.WindowUrgencyChanged;
            if (windows[e.id]) {
                const m = Object.assign({}, windows);
                m[e.id] = Object.assign({}, m[e.id], { is_urgent: e.urgent });
                windows = m;
            }
        } else if (ev.OverviewOpenedOrClosed) {
            overviewOpen = ev.OverviewOpenedOrClosed.is_open;
        } else if (ev.KeyboardLayoutsChanged) {
            const k = ev.KeyboardLayoutsChanged.keyboard_layouts;
            keyboardLayout = k.names[k.current_idx] || "";
        } else if (ev.KeyboardLayoutSwitched) {
            // names arrive only with KeyboardLayoutsChanged; ask again
            send("KeyboardLayouts");
        }
    }

    Socket {
        id: events
        path: root.socketPath
        connected: root.available
        onConnectedChanged: {
            if (connected) {
                write('"EventStream"\n');
                flush();
            } else if (root.available) {
                reconnect.start();
            }
        }
        parser: SplitParser {
            onRead: line => {
                try {
                    const msg = JSON.parse(line);
                    if (msg.Ok !== undefined) return;   // the handshake reply
                    root.handle(msg);
                } catch (e) {
                    console.warn("niri: bad event", e);
                }
            }
        }
    }

    Socket {
        id: cmd
        path: root.socketPath
        onConnectedChanged: if (connected) root.flush()
        parser: SplitParser {
            onRead: line => {
                const msg = JSON.parse(line);
                if (msg.Err) console.warn("niri:", msg.Err);
                else if (msg.Ok && msg.Ok.KeyboardLayouts) {
                    const k = msg.Ok.KeyboardLayouts;
                    root.keyboardLayout = k.names[k.current_idx] || "";
                }
            }
        }
    }

    // Niri restarted or the socket dropped: try again shortly.
    Timer {
        id: reconnect
        interval: 1500
        onTriggered: events.connected = true
    }
}
