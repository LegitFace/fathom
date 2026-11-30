import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Region selector for one output. The screen is frozen when it opens; drag to select, click for the
// whole screen, Esc or right-click to cancel. The crop is taken from the frozen frame at native resolution.
PanelWindow {
    id: win
    required property ShellScreen modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "fathom-capture"
    visible: Capture.selecting       // hidden before it is destroyed (services/Capture.qml)
    WlrLayershell.keyboardFocus: Quickshell.env("FATHOM_DEV_NOFOCUS") ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

    readonly property real dpr: modelData.devicePixelRatio || 1
    // Selection in logical pixels; w/h 0 until a drag starts.
    property real sx: 0
    property real sy: 0
    property real sw: 0
    property real sh: 0
    property bool dragging: false
    property bool square: false
    property point cursor: Qt.point(width / 2, height / 2)
    readonly property bool hasSel: sw > 2 && sh > 2

    // Kept for the session and only hidden between shots. The frozen frame is an image saved by
    // bin/grab.qml in its own process (services/Capture.qml): no screen capture in the shell.
    readonly property bool ready: frame.status === Image.Ready
    onVisibleChanged: {
        if (!visible) return;
        sx = 0; sy = 0; sw = 0; sh = 0;
        dragging = false;
        square = false;
        cursor = Qt.point(width / 2, height / 2);
    }
    Image {
        id: frame
        anchors.fill: parent
        source: Capture.frames[win.modelData.name] ?? ""
        cache: false
        smooth: false
        // No frame for this output (the helper failed): don't leave an invisible grab up.
        onStatusChanged: if (status === Image.Error && Capture.selecting) Capture.cancel()
    }

    // The crop: a texture of exactly the selection, rendered behind the frame so it's live but unseen.
    ShaderEffectSource {
        id: crop
        z: -1
        width: Math.max(1, win.hasSel ? win.sw : win.width)
        height: Math.max(1, win.hasSel ? win.sh : win.height)
        sourceItem: frame
        sourceRect: win.hasSel ? Qt.rect(win.sx, win.sy, win.sw, win.sh) : Qt.rect(0, 0, win.width, win.height)
        textureSize: Qt.size(Math.round(width * win.dpr), Math.round(height * win.dpr))
        live: true
        hideSource: false
    }
    function save() {
        const path = Capture.nextPath();
        const size = Qt.size(Math.round(crop.width * dpr), Math.round(crop.height * dpr));
        crop.grabToImage(r => {
            if (r.saveToFile(path)) Capture.finish(path);
            else Capture.cancel();
        }, size);
    }

    Item {
        anchors.fill: parent
        visible: win.ready
        readonly property color shade: Qt.rgba(0, 0, 0, 0.45)
        Rectangle { x: 0; y: 0; width: parent.width; height: win.hasSel ? win.sy : parent.height; color: parent.shade }
        Rectangle { visible: win.hasSel; x: 0; y: win.sy; width: win.sx; height: win.sh; color: parent.shade }
        Rectangle { visible: win.hasSel; x: win.sx + win.sw; y: win.sy; width: parent.width - win.sx - win.sw; height: win.sh; color: parent.shade }
        Rectangle { visible: win.hasSel; x: 0; y: win.sy + win.sh; width: parent.width; height: parent.height - win.sy - win.sh; color: parent.shade }

        Rectangle { visible: !win.dragging; x: Math.round(win.cursor.x); width: 1; height: parent.height; color: Theme.alpha(Theme.fg, 0.35) }
        Rectangle { visible: !win.dragging; y: Math.round(win.cursor.y); height: 1; width: parent.width; color: Theme.alpha(Theme.fg, 0.35) }

        Rectangle {
            visible: win.hasSel
            x: win.sx; y: win.sy; width: win.sw; height: win.sh
            color: "transparent"
            border.width: 1.5
            border.color: Theme.accent
            Repeater {
                model: [[0, 0], [1, 0], [0, 1], [1, 1]]
                Rectangle {
                    required property var modelData
                    width: 7; height: 7; radius: 1.5
                    color: Theme.accent
                    x: modelData[0] * parent.width - width / 2
                    y: modelData[1] * parent.height - height / 2
                }
            }
        }
        Rectangle {
            visible: win.hasSel
            readonly property bool above: win.sy + win.sh + 40 > win.height
            x: Math.max(8, Math.min(win.width - width - 8, win.sx))
            y: above ? win.sy - height - 10 : win.sy + win.sh + 10
            width: dims.implicitWidth + 20
            height: 26
            radius: 13
            color: Theme.alpha(Theme.bg, 0.85)
            border.width: 1
            border.color: Theme.line2
            Mono {
                id: dims
                anchors.centerIn: parent
                color: Theme.fg
                text: Math.round(win.sw * win.dpr) + " × " + Math.round(win.sh * win.dpr) + (win.square ? "  ·  1:1" : "")
            }
        }

        // Magnifier: 15 × 15 pixels around the cursor, blown up with hard pixel edges.
        Rectangle {
            id: loupe
            visible: Config.capture.loupe
            readonly property int span: 15
            width: 135; height: 135 + 24
            radius: Theme.radiusSmall
            color: Theme.alpha(Theme.bg, 0.9)
            border.width: 1
            border.color: Theme.line2
            x: win.cursor.x + 24 + width > win.width ? win.cursor.x - 24 - width : win.cursor.x + 24
            y: win.cursor.y + 24 + height > win.height ? win.cursor.y - 24 - height : win.cursor.y + 24
            clip: true
            ShaderEffectSource {
                x: 1; y: 1
                width: parent.width - 2
                height: parent.width - 2
                sourceItem: frame
                sourceRect: Qt.rect(win.cursor.x - loupe.span / 2, win.cursor.y - loupe.span / 2, loupe.span, loupe.span)
                smooth: false
            }
            Rectangle {
                readonly property real cell: (loupe.width - 2) / loupe.span
                x: 1 + cell * Math.floor(loupe.span / 2)
                y: 1 + cell * Math.floor(loupe.span / 2)
                width: cell; height: cell
                color: "transparent"
                border.width: 1.5
                border.color: Theme.accent
            }
            Mono {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                size: 9.5
                color: Theme.fg
                text: Math.round(win.cursor.x * win.dpr) + ", " + Math.round(win.cursor.y * win.dpr)
            }
        }

        // Hint, at the bottom so it never covers the bar.
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            width: hint.implicitWidth + 32
            height: 32
            radius: 16
            color: Theme.alpha(Theme.bg, 0.85)
            border.width: 1
            border.color: Theme.line2
            opacity: win.dragging ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
            Mono { id: hint; anchors.centerIn: parent; color: Theme.mute; text: "Drag to select · Shift for a square · click for the whole screen · Esc to cancel" }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property point origin
        onPositionChanged: m => {
            win.cursor = Qt.point(m.x, m.y);
            if (!pressed) return;
            win.dragging = true;
            win.square = (m.modifiers & Qt.ShiftModifier) !== 0;
            span(m.x, m.y);
        }
        // Shift keeps it square, clamped so the square stays on screen.
        function span(px, py) {
            let w = Math.abs(px - origin.x), h = Math.abs(py - origin.y);
            if (win.square) {
                const room = Math.min(px < origin.x ? origin.x : win.width - origin.x, py < origin.y ? origin.y : win.height - origin.y);
                w = h = Math.min(Math.max(w, h), room);
            }
            win.sx = px < origin.x ? origin.x - w : origin.x;
            win.sy = py < origin.y ? origin.y - h : origin.y;
            win.sw = w;
            win.sh = h;
        }
        onPressed: m => {
            if (m.button === Qt.RightButton) { Capture.cancel(); return; }
            origin = Qt.point(m.x, m.y);
            win.sw = 0; win.sh = 0;
        }
        onReleased: m => {
            if (m.button !== Qt.LeftButton || !win.ready) return;
            win.dragging = false;
            win.save();        // no selection: the whole screen
        }
    }
    Item {
        focus: true
        Keys.onEscapePressed: Capture.cancel()
        Keys.onReturnPressed: win.save()
        // Shift mid-drag reshapes at once, without waiting for the pointer to move.
        Keys.onPressed: e => { if (e.key === Qt.Key_Shift && area.pressed) { win.square = true; area.span(win.cursor.x, win.cursor.y); } }
        Keys.onReleased: e => { if (e.key === Qt.Key_Shift && area.pressed) { win.square = false; area.span(win.cursor.x, win.cursor.y); } }
    }
}
