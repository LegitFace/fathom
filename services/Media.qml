pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property var players: Mpris.players.values
    property MprisPlayer manual: null
    // The one the user picked, else whatever is playing, else the first.
    readonly property MprisPlayer active: (manual && players.indexOf(manual) !== -1) ? manual
        : (players.find(p => p.isPlaying) ?? players[0] ?? null)
    property int watchers: 0

    function select(p) { manual = p; }
    function cycle() {
        if (players.length < 2) return;
        manual = players[(players.indexOf(active) + 1) % players.length];
    }
    // Track length in seconds. Read from the metadata first: some players (Sonora) send the
    // length after the track starts, and `length` doesn't always pick that up.
    function lengthOf(p) {
        const us = Number(p?.metadata?.["mpris:length"] ?? 0);
        return us > 0 ? us / 1e6 : (p?.length ?? 0);
    }
    function fmt(sec) {
        if (!isFinite(sec) || sec < 0) return "0:00";
        const s = Math.floor(sec % 60);
        return Math.floor(sec / 60) + ":" + (s < 10 ? "0" : "") + s;
    }

    // MPRIS doesn't push position updates; refresh only while a progress bar is visible.
    Timer {
        running: root.watchers > 0 && (root.active?.isPlaying ?? false)
        interval: 1000
        repeat: true
        onTriggered: root.active.positionChanged()
    }
}
