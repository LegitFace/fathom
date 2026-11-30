pragma Singleton
import QtQuick
import Quickshell
import qs.config

// Which popup is open, on which screen, and where it hangs from.
// One popup at a time keeps focus handling simple and predictable.
Singleton {
    id: root

    property string panel: ""           // launcher | quicksettings | calendar | media | power | clipboard | notifications | system | capture | network
    property string screen: ""          // output name
    property real anchorX: 0            // centre of the bar item that opened it, in screen coords
    property bool settingsOpen: false
    property string settingsPage: "appearance"
    property var sync: null             // NiriSync or HyprSync, for Settings to show include status
    property var settingsIndex: []      // settings search index, built once per session
    property var dev: ({})              // FATHOM_DEV test hooks (settings flick, module editor)

    readonly property var panels: ["launcher", "quicksettings", "calendar", "media", "power", "clipboard", "notifications", "system", "capture", "network"]
    function open(name, screenName, x) {
        // A mistyped name (`fathom panel …`) would open an empty layer that only holds the keyboard.
        if (panels.indexOf(name) === -1) { console.warn("no panel named '" + name + "'; there is " + panels.join(", ")); return; }
        panel = name;
        screen = screenName || Config.onlyOutput || Compositor.focusedOutput || (Quickshell.screens[0]?.name ?? "");
        anchorX = x ?? -1;
    }
    function toggle(name, screenName, x) {
        if (panel === name && (!screenName || screen === screenName)) close();
        else open(name, screenName, x);
    }
    function close() { panel = ""; }
    function openSettings(page) {
        close();
        if (page) settingsPage = page;
        settingsOpen = true;
    }
}
