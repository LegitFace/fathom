pragma Singleton
import QtQuick
import Quickshell

// The compositor Fathom runs under, picked from the environment. The rest of the shell talks to
// this, never to a backend. Both backends expose:
//   workspaces  [{ id, idx, name, output, is_active, is_focused, is_urgent }]
//   windows     { id: { id, title, app_id, workspace_id, is_focused } }
Singleton {
    readonly property string name: Niri.available ? "niri" : Hypr.available ? "hyprland" : ""
    readonly property var backend: Niri.available ? Niri : Hypr

    readonly property var workspaces: backend.workspaces
    readonly property var windows: backend.windows
    readonly property var focusedWindow: backend.focusedWindow
    readonly property string focusedOutput: backend.focusedOutput
    readonly property string keyboardLayout: backend.keyboardLayout

    function workspacesOn(output) { return workspaces.filter(w => w.output === output); }
    function focusWorkspace(id) { backend.focusWorkspace(id); }
    function focusWindow(id) { backend.focusWindow(id); }
    function stepWorkspace(delta) { backend.stepWorkspace(delta); }
    function nextLayout() { backend.nextLayout(); }
    function quit() { backend.quit(); }
}
