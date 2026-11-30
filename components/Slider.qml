import QtQuick
import qs.config

Item {
    id: s
    property real value: 0          // 0..to
    property real to: 1
    property real from: 0
    property real step: 0
    property color fillColor: Theme.fg
    signal moved(real value)
    implicitWidth: 160
    implicitHeight: 20

    readonly property real frac: Math.max(0, Math.min(1, (value - from) / (to - from)))
    readonly property bool hot: ma.containsMouse || ma.pressed

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: s.hot ? 4 : 2
        radius: 2
        color: Theme.line2
        Behavior on height { Anim { duration: Theme.fast } }
        Rectangle {
            width: s.frac * parent.width
            height: parent.height
            radius: 2
            color: s.fillColor
        }
    }
    Rectangle {
        width: 12; height: 12; radius: 3
        anchors.verticalCenter: parent.verticalCenter
        x: s.frac * (s.width - width)
        color: s.fillColor
        scale: s.hot ? 1 : 0
        rotation: ma.pressed ? 45 : 0
        Behavior on scale { Anim { duration: Theme.fast } }
        Behavior on rotation { Anim { duration: Theme.fast } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function upd(x) {
            let v = s.from + Math.max(0, Math.min(1, (x - 4) / s.width)) * (s.to - s.from);
            if (s.step > 0) v = Math.round(v / s.step) * s.step;
            s.moved(v);
        }
        onPressed: e => upd(e.x)
        onPositionChanged: e => { if (pressed) upd(e.x); }
        onWheel: e => s.moved(Math.max(s.from, Math.min(s.to, s.value + (e.angleDelta.y > 0 ? 1 : -1) * (s.step || (s.to - s.from) / 50))))
    }
}
