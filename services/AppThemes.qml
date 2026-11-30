pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Fathom's colours in other apps (Settings → App themes), following every palette or mode change;
// Spotify (Spicetify) only on request, because applying restarts it.
// The file work is bin/app-themes; each app is opt-in, and turning one off restores its original.
// Never touches anything in `fathom try`.
Singleton {
    id: root

    readonly property var on: Config.apps
    property string spotifyStatus: ""
    property var applied: ({})      // target -> last state sent, so turning off runs once

    function hex(c) { return Qt.rgba(c.r, c.g, c.b, 1).toString(); }
    readonly property var env: ({
        BG: hex(Theme.bg), BG2: hex(Qt.tint(Theme.bg, Theme.alpha(Theme.fg, Theme.light ? 0.05 : 0.06))),
        FG: hex(Theme.fg), MUTE: hex(Theme.mute), ACCENT: hex(Theme.accent), ACCENT2: hex(Theme.accent2),
        ON_ACCENT: hex(Theme.onAccent), DANGER: hex(Theme.danger), LIGHT: Theme.light ? "1" : "0"
    })
    onEnvChanged: soon.restart()
    readonly property var targets: ["gtk", "qt", "ghostty", "kitty", "alacritty", "foot", "wezterm", "zen", "discord", "btop", "fuzzel", "neovim", "helix", "zed"]
    readonly property string wanted: targets.map(t => on[t]).join()
    onWantedChanged: soon.restart()
    Timer { id: soon; interval: 800; onTriggered: root.sync() }
    function start() { if (!Config.tryMode) soon.restart(); }

    function sync() {
        if (Config.tryMode || !Config.ready) return;
        const steps = [];
        for (const t of targets) {
            const want = on[t] ? "on" : "off";
            // "on" re-applies every time (colours changed); "off" only once, when switched off.
            if (want === "on" || applied[t] === "on") steps.push(t + " " + want);
        }
        const next = {};
        for (const t of targets) next[t] = on[t] ? "on" : "off";
        applied = next;
        if (!steps.length) return;
        run.command = ["sh", "-c", steps.map(s => `"${Quickshell.shellDir}/bin/app-themes" ${s}`).join("; ")];
        run.running = true;
    }
    Process {
        id: run
        environment: root.env
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("app-themes:", text.trim()) }
    }

    function applySpotify() { spotifyStatus = "Applying… Spotify will restart"; spot.command = [Quickshell.shellDir + "/bin/app-themes", "spotify", "on"]; spot.running = true; }
    function restoreSpotify() { spotifyStatus = "Restoring…"; spot.command = [Quickshell.shellDir + "/bin/app-themes", "spotify-restore", "on"]; spot.running = true; }
    Process {
        id: spot
        environment: root.env
        stderr: StdioCollector { id: spotErr }
        onExited: code => root.spotifyStatus = code === 0 ? "Done" : "Failed: " + (spotErr.text.trim().split("\n").pop() || "exit " + code)
    }
}
