import QtQuick
import qs.config

// In-place build-up: the item fades in after a short per-index delay, so a panel
// assembles from its parts. Nothing moves. Put it inside the item to animate:
// `Rise { index: 2 }` (an invisible Item, so Layouts ignore it).
Item {
    id: r
    visible: false
    width: 0
    height: 0
    property Item target: parent
    property int index: 0
    property bool auto: true

    function play() {
        if (!target) return;
        anim.stop();
        if (!Theme.motion) { target.opacity = 1; return; }
        target.opacity = 0;
        anim.start();
    }

    SequentialAnimation {
        id: anim
        PauseAnimation { duration: Math.max(0, Math.min(r.index, 14)) * Theme.stagger }
        NumberAnimation { target: r.target; property: "opacity"; to: 1; duration: Theme.reveal; easing.type: Easing.OutCubic }
    }

    Component.onCompleted: if (target && auto) play()
}
