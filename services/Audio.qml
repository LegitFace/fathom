pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: sink?.ready ?? false

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)

    // Emitted only for user-visible changes, drives the OSD.
    signal changed(string kind)

    function setVolume(v) {
        if (!sink?.audio) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1.5, v));
    }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }
    function setMicVolume(v) {
        if (!source?.audio) return;
        source.audio.muted = false;
        source.audio.volume = Math.max(0, Math.min(1.5, v));
    }
    function toggleMicMute() { if (source?.audio) source.audio.muted = !source.audio.muted; }
    function setSink(node) { Pipewire.preferredDefaultAudioSink = node; }
    function setSource(node) { Pipewire.preferredDefaultAudioSource = node; }

    function nodeName(n) { return n?.description || n?.nickname || n?.name || "Unknown"; }

    function icon(vol, isMuted) {
        if (isMuted || vol <= 0.001) return "volume-x";
        return vol < 0.34 ? "volume" : vol < 0.67 ? "volume-1" : "volume-2";
    }

    // Binds the audio properties of default nodes and visible streams.
    PwObjectTracker {
        objects: [root.sink, root.source].concat(root.sinks, root.sources, root.streams)
    }

    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() { root.changed("volume"); }
        function onMutedChanged() { root.changed("volume"); }
    }
    Connections {
        target: root.source?.audio ?? null
        function onMutedChanged() { root.changed("mic"); }
    }
}
