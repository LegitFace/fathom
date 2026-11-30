import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

Item {
    id: ws
    property string output
    readonly property var c: Config.workspaces
    readonly property var list: c.allOutputs ? Compositor.workspaces : Compositor.workspacesOn(output)
    readonly property int activeIdx: list.findIndex(w => w.is_active && (c.allOutputs ? w.output === output : true))
    implicitWidth: row.implicitWidth
    implicitHeight: 30

    function label(w) {
        const custom = c.labels[w.idx];
        if (c.style === "names") return custom || w.name || String(w.idx);
        return custom || String(w.idx).padStart(2, "0");
    }

    // Stretchy highlight: the leading edge moves first, the trailing edge catches up,
    // so the pill elongates toward the new workspace and then settles.
    Rectangle {
        id: pill
        readonly property Item target: ws.activeIdx >= 0 && rep.count > ws.activeIdx ? rep.itemAt(ws.activeIdx) : null
        readonly property real tl: target ? target.x : 0
        readonly property real tr: target ? target.x + target.width : 0
        property real l: tl
        property real r: tr
        Behavior on l { NumberAnimation { duration: pill.tl < pill.l ? Theme.med : Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.enter } }
        Behavior on r { NumberAnimation { duration: pill.tr > pill.r ? Theme.med : Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.enter } }
        visible: target !== null && ws.c.style !== "dots"
        x: l
        width: r - l
        height: 26
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color: Theme.hover
        border.width: 1
        border.color: Theme.line2
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: ws.c.style === "dots" ? 2 : 0
        Repeater {
            id: rep
            // Keyed by id so delegates survive the compositor's updates and their state can animate.
            model: ScriptModel { values: ws.list.map(w => w.id) }
            MouseArea {
                id: item
                required property int modelData
                readonly property var w: ws.list.find(x => x.id === modelData) ?? ({})
                readonly property bool active: (w.is_active ?? false) && w.output === ws.output
                readonly property bool empty: w.active_window_id === null
                readonly property bool urgent: w.is_urgent ?? false
                width: ws.c.style === "dots" ? 18 : lbl.implicitWidth + 22
                height: 30
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Compositor.focusWorkspace(modelData)

                Mono {
                    id: lbl
                    visible: ws.c.style !== "dots"
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1
                    size: 11
                    text: ws.label(item.w)
                    color: item.urgent ? Theme.danger : item.active || item.containsMouse ? Theme.fg : item.empty ? Theme.dim : Theme.mute
                    Behavior on color { CAnim {} }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: ws.c.style === "dots" ? parent.verticalCenter : undefined
                    anchors.bottom: ws.c.style === "dots" ? undefined : parent.bottom
                    anchors.bottomMargin: 5
                    width: ws.c.style === "dots" ? (item.active ? 14 : 6) : 4
                    height: ws.c.style === "dots" ? 6 : 3
                    radius: 1
                    color: item.urgent ? Theme.danger : item.active ? Theme.accent : (ws.c.style === "dots" ? (item.empty ? Theme.line2 : Theme.mute) : Theme.fg)
                    scale: ws.c.style === "dots" || item.active ? 1 : 0
                    Behavior on scale { Anim {} }
                    Behavior on width { Anim {} }
                    Behavior on color { CAnim {} }
                }
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => Compositor.stepWorkspace(e.angleDelta.y > 0 ? -1 : 1)
    }
}
