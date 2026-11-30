import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// An image wallpaper. The file is first scaled to this screen (bin/wall-cache, streamed and
// cached), so an 8K original never gets decoded here. Once it's fully on screen (freeze(),
// called by Wallpaper after the fade), a frozen snapshot keeps the texture and the decoded
// copy is dropped: otherwise Qt holds it for good (measured: +22 MB per change on two monitors).
Item {
    id: pic
    property string path
    readonly property bool ready: img.status === Image.Ready || path === ""
    readonly property string mode: Config.wallpaper.fill

    Process {
        running: pic.path !== "" && pic.width > 0
        command: [Quickshell.shellDir + "/bin/wall-cache", Math.round(pic.width) + "x" + Math.round(pic.height), pic.mode, pic.path]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim().split("\t")[1];
                if (out) img.source = "file://" + out;
            }
        }
    }

    Image {
        id: img
        anchors.fill: parent
        asynchronous: true
        cache: false
        sourceSize: Qt.size(pic.width, pic.height)
        fillMode: pic.mode === "fit" ? Image.PreserveAspectFit : Image.PreserveAspectCrop
    }
    // Sits under the image until frozen. live: false re-renders only on request, so it keeps
    // the frame after the image empties. Keep `sourceItem` set: clearing it drops the texture.
    // (Qt skips rendering invisible items, so this must happen while the wallpaper is showing.)
    ShaderEffectSource {
        id: snap
        anchors.fill: parent
        z: -1
        sourceItem: img
        live: false
    }
    function freeze() {
        if (path === "" || img.status !== Image.Ready) return;
        snap.scheduleUpdate();
        release.start();
    }
    Timer {
        id: release
        interval: 300         // a few frames for the snapshot to render
        onTriggered: { snap.hideSource = true; img.source = ""; }
    }
    // Darken, for busy images under the bar and popups.
    Rectangle { anchors.fill: parent; color: "black"; opacity: Config.wallpaper.dim }
}
