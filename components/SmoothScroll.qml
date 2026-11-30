import QtQuick
import qs.config

// Smooth mouse-wheel scrolling for a Flickable: each notch glides instead of jumping, at the
// display's refresh rate. Touchpads keep direct 1:1 scrolling.
// Usage: inside a Flickable, `SmoothScroll { flick: myFlickable }`.
WheelHandler {
    id: h
    required property Flickable flick
    // A fifth of the view per notch; spinning fast (notches < 120 ms apart) speeds up to 2.5×.
    readonly property real step: Math.max(90, flick.height * 0.2)
    property real boost: 1
    property real lastWheel: 0
    property real goal: flick.contentY
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    target: null

    readonly property real maxY: Math.max(0, flick.contentHeight - flick.height)

    onWheel: e => {
        // Touchpads scroll in phases (begin/update/end); wheels don't. (On Wayland a mouse wheel
        // also reports a small pixel delta, so that can't tell them apart.)
        if (e.phase !== Qt.NoScrollPhase && e.pixelDelta.y !== 0) {
            anim.stop();
            flick.contentY = Math.max(0, Math.min(maxY, flick.contentY - e.pixelDelta.y));
            goal = flick.contentY;
            return;
        }
        const now = Date.now();
        boost = now - lastWheel < 120 ? Math.min(2.5, boost * 1.25) : 1;
        lastWheel = now;
        // Keep going from where the last notch was heading, so fast spins add up.
        const from = anim.running ? goal : flick.contentY;
        goal = Math.max(0, Math.min(maxY, from - e.angleDelta.y / 120 * step * boost));
        anim.to = goal;
        anim.restart();
    }

    property NumberAnimation anim: NumberAnimation {
        target: h.flick
        property: "contentY"
        duration: Theme.motion ? 180 : 0
        easing.type: Easing.OutCubic
    }
}
