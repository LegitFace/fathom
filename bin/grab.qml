// Screen capture in its own short-lived process, so a capture problem can never take the shell
// down (capturing inside the shell crashed Qt's Wayland client).
//   DIR=<dir>                     every output to <dir>/<output>.bmp (the region selector's frames)
//   ONLY=<output> FILE=<png>      one output to a file
//   CROP=x,y,w,h                  with FILE: just that rectangle, in the output's logical pixels
//   POINTER=1                     include the cursor
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root
    readonly property string only: Quickshell.env("ONLY") ?? ""
    readonly property string file: Quickshell.env("FILE") ?? ""
    readonly property var crop: {
        const c = (Quickshell.env("CROP") ?? "").split(",").map(Number);
        return c.length === 4 && c.every(isFinite) && c[2] > 0 && c[3] > 0 ? c : null;
    }
    readonly property var targets: Quickshell.screens.filter(s => !only || s.name === only)
    property int left: targets.length
    function done() { if (--left <= 0) Qt.quit(); }

    Variants {
        model: root.targets
        PanelWindow {
            id: w
            required property ShellScreen modelData
            readonly property real dpr: modelData.devicePixelRatio || 1
            screen: modelData
            anchors { top: true; left: true }
            implicitWidth: 1
            implicitHeight: 1
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            // Overlay, not Background: a surface hidden under windows gets frame callbacks throttled to
            // ~1/s, which held the grab for a second. It's 1x1, transparent and takes no input.
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "fathom-grab"
            mask: Region {}
            ScreencopyView {
                id: view
                width: w.modelData.width
                height: w.modelData.height
                captureSource: w.modelData
                live: false
                paintCursor: Quickshell.env("POINTER") === "1"
                onHasContentChanged: if (hasContent) save.start()
            }
            ShaderEffectSource {
                id: part
                visible: false
                sourceItem: root.crop ? view : null
                sourceRect: root.crop ? Qt.rect(root.crop[0], root.crop[1], root.crop[2], root.crop[3]) : Qt.rect(0, 0, 0, 0)
                width: root.crop ? root.crop[2] : 1
                height: root.crop ? root.crop[3] : 1
            }
            Timer {
                id: save
                interval: 20          // let the frame reach the scene graph
                onTriggered: {
                    const src = root.file && root.crop ? part : view;
                    const size = Qt.size(Math.round(src.width * w.dpr), Math.round(src.height * w.dpr));
                    src.grabToImage(r => {
                        r.saveToFile(root.file || (Quickshell.env("DIR") + "/" + w.modelData.name + ".bmp"));
                        root.done();
                    }, size);
                }
            }
        }
    }
    Timer { running: true; interval: 4000; onTriggered: Qt.quit() }   // never linger
}
