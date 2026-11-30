import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Desktop background for one output, on the background layer.
// A new wallpaper fades in over the old one in place; the old one is then destroyed.
PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "fathom-wallpaper"
    color: Theme.bg

    readonly property string source: Config.wallpaperFor(modelData.name)
    property Item current: null

    Component {
        id: layer
        Item {
            id: l
            objectName: "wallLayer"
            property string source
            anchors.fill: parent
            opacity: 0
            readonly property bool ready: loader.item?.ready ?? false
            // On screen and fully opaque: images can now freeze into a texture and drop the decoded copy.
            function settled() { loader.item?.freeze?.(); }
            onReadyChanged: if (ready) fadeIn.start()
            // Built-ins are ready the moment they exist, so there's no change to react to.
            Component.onCompleted: if (ready) fadeIn.start()
            Loader {
                id: loader
                anchors.fill: parent
                sourceComponent: l.source.startsWith("builtin:") ? builtin : picture
            }
            Component { id: builtin; Builtin { name: l.source.slice(8) } }
            Component { id: picture; Picture { path: l.source.replace(/^~/, Quickshell.env("HOME")) } }
            NumberAnimation {
                id: fadeIn
                target: l
                property: "opacity"
                to: 1
                duration: Theme.motion ? 420 : 0
                easing.type: Easing.OutCubic
                onFinished: win.settle(l)
            }
        }
    }

    property string shown: ""
    property real topZ: 0
    function show(src) {
        if (!src || (src === shown && !force)) return;
        shown = src;
        layer.createObject(win.contentItem, { source: src, z: ++topZ });
    }
    property bool force: false
    function reload() { force = true; show(source); force = false; }
    // The new layer is fully opaque now: drop only what's underneath it (a newer one may be fading in above).
    function settle(top) {
        for (const c of Array.from(win.contentItem.children))
            if (c.objectName === "wallLayer" && c.z < top.z) c.destroy();
        current = top;
        top.settled();
    }

    onSourceChanged: show(source)
    Component.onCompleted: show(source)
    // Images are scaled for this exact size and fill mode; redo them when either changes.
    Connections {
        target: Config.wallpaper
        function onFillChanged() { if (!win.source.startsWith("builtin:")) win.reload(); }
    }
    onWidthChanged: resized.restart()
    onHeightChanged: resized.restart()
    Timer { id: resized; interval: 300; onTriggered: if (!win.source.startsWith("builtin:")) win.reload() }
}
