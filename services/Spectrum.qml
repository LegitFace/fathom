pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.config

// Audio spectrum from cava (PipeWire input, raw ascii output). One shared process, running only
// while something that shows it is on screen (ref/unref) and, by default, only while a player
// is playing. Frame rate is capped, so redraws happen at that rate, not the monitor's.
// It listens to the active player's own stream, so calls and game sound don't move it: the
// MPRIS service's process is matched to a PipeWire output stream (by process, then by name).
// With visualizer.source = "all", or when no player is playing, it hears the default sink.
// If a player is playing but its stream isn't found (yet), cava is stopped instead of falling
// back to everything: otherwise a voice call would move the bars.
Singleton {
    id: root

    property var levels: []           // 0..1, Config.visualizer.bands values
    property int users: 0
    readonly property bool available: cavaPath !== ""
    property string cavaPath: ""
    readonly property var c: Config.visualizer
    readonly property bool playing: Media.players.some(p => p.isPlaying)

    // Something on screen wants a spectrum. `matched` is false only when a player is playing and
    // its stream can't be found; cava then stays off, and the poll below keeps looking.
    readonly property bool wanted: available && users > 0 && (playing || !c.onlyWhilePlaying)
    property bool matched: true
    readonly property bool running: wanted && matched

    // cava's `source`: a stream's object.serial, or "auto" (the default sink, i.e. everything).
    property string source: "auto"
    readonly property var player: Media.active
    onPlayerChanged: find.restart()
    // Nothing playing: hear everything (settings allow cava to stay on). Something starts: don't
    // let 300ms of the default sink -- voice chat included -- move the bars while we look again.
    onPlayingChanged: {
        if (!playing && c.source !== "all") source = "auto";
        else if (playing && source === "auto" && c.source !== "all") matched = false;
        find.restart();
    }

    // One entry per output stream; a stream reopening (sometimes on every track) changes it.
    readonly property string streamIds: Pipewire.nodes.values
        .filter(n => n.isStream && n.properties && n.properties["media.class"] === "Stream/Output/Audio")
        .map(n => String(n.id)).sort().join(",")
    onStreamIdsChanged: if (wanted) find.restart()
    Connections { target: root.c; function onSourceChanged() { find.restart(); } }

    Timer { id: find; interval: 300; onTriggered: root.findStream() }
    // No stream matched yet: look again until one shows up, so the bars come back on their own.
    Timer {
        interval: 1200; repeat: true
        running: root.wanted && !root.matched
        onTriggered: root.findStream()
    }

    function findStream() {
        const p = player;
        // "Everything", no player, or nothing playing: the default sink is the right thing.
        if (c.source === "all" || !p || !p.isPlaying) { source = "auto"; matched = true; return; }
        if (!p.dbusName) { matched = false; return; }
        finder.dbus = p.dbusName;
        finder.command = ["sh", "-c", 'busctl --user status "$1" 2>/dev/null | sed -n "s/^PID=/pid /p"; pw-dump 2>/dev/null', "sh", p.dbusName];
        finder.running = true;
    }
    Process {
        id: finder
        property string dbus: ""
        stdout: StdioCollector {
            onStreamFinished: {
                // The player changed while pw-dump ran; its answer is stale.
                if (finder.dbus !== root.player?.dbusName) return;
                const nl = text.indexOf("\n");
                const pid = text.startsWith("pid ") ? text.slice(4, nl).trim() : "";
                let nodes = [];
                try { nodes = JSON.parse(text.startsWith("pid ") ? text.slice(nl + 1) : text); } catch (e) { return; }
                const outs = nodes
                    .filter(o => o.info?.props?.["media.class"] === "Stream/Output/Audio")
                    .map(o => ({ p: o.info.props, live: o.info.state === "running" }));
                const byPid = pid ? outs.filter(o => String(o.p["application.process.id"]) === pid) : [];
                const names = [root.player?.identity, root.player?.desktopEntry, (root.player?.dbusName ?? "").split(".")[3]]
                    .filter(x => x).map(x => x.toLowerCase());
                const byName = outs.filter(o => names.some(n => ["application.name", "application.process.binary", "node.name"]
                    .some(k => String(o.p[k] ?? "").toLowerCase().indexOf(n) !== -1)));
                // Same app may have several streams (browser tabs): prefer one that is playing.
                const pool = (byPid.length ? byPid : byName).sort((a, b) => (a.live ? 0 : 1) - (b.live ? 0 : 1));
                const hit = pool[0];
                if (hit && hit.p["object.serial"] !== undefined) {
                    root.source = String(hit.p["object.serial"]);
                    root.matched = true;
                } else {
                    root.matched = false;
                }
            }
        }
    }

    // A new source needs a new cava: stop it for a moment and the binding starts it again.
    property bool cycling: false
    property bool stopping: false      // the next exit is ours, not a crash
    function kick() {
        if (!running || cycling) return;
        stopping = true;
        cycling = true;
        Qt.callLater(() => cycling = false);
    }
    onSourceChanged: kick()

    function ref() { users++; }
    function unref() { users = Math.max(0, users - 1); }

    // Bars fall to rest when the stream stops rather than freeze mid-frame.
    onRunningChanged: {
        if (running) find.restart();
        else levels = [];
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v cava"]
        stdout: StdioCollector { onStreamFinished: root.cavaPath = text.trim() }
    }

    Process {
        id: cava
        // If cava dies on its own (PipeWire restarted, target went away first), stop until the
        // lookup finds a valid stream again. Never restart it with a stale target: cava falls
        // back to the microphone when the target doesn't exist.
        running: root.running && !root.cycling
        onExited: {
            if (root.stopping) { root.stopping = false; return; }
            if (!root.running) return;
            root.matched = false;
        }
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";");
                const out = new Array(v.length - 1);
                for (let i = 0; i < out.length; i++) out[i] = v[i] / 1000;
                root.levels = out;
            }
        }
        command: ["sh", "-c", `f="\${XDG_RUNTIME_DIR:-/tmp}/fathom-cava.conf"
cat > "$f" <<CONF
[general]
bars = ${root.c.bands}
framerate = ${root.c.fps}
autosens = 1
[input]
method = pipewire
source = ${root.source}
[output]
channels = mono
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59
frame_delimiter = 10
[smoothing]
noise_reduction = 70
CONF
exec cava -p "$f"`]
    }
}
