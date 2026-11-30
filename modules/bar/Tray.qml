import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.config
import qs.components

// Tray icons, foldable behind the arrow after them. Folded, only items asking for attention
// stay out; the rest shrink away in place.
Row {
    id: tray
    property var win
    readonly property bool collapsed: Config.bar.trayCollapsed
    spacing: 0

    Repeater {
        model: SystemTray.items
        MouseArea {
            id: it
            required property SystemTrayItem modelData
            readonly property bool shown: !tray.collapsed || modelData.status === Status.NeedsAttention
            width: shown ? 30 : 0
            visible: width > 0
            opacity: shown ? 1 : 0
            clip: true
            Behavior on width { Anim { duration: Theme.med } }
            Behavior on opacity { Anim { duration: Theme.fast } }
            height: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: e => {
                if (e.button === Qt.MiddleButton) modelData.secondaryActivate();
                else if (e.button === Qt.RightButton || modelData.onlyMenu) {
                    const p = it.mapToItem(null, 0, tray.win.atBottom ? 0 : height + 4);
                    modelData.display(tray.win, p.x, p.y);
                } else modelData.activate();
            }
            onWheel: w => modelData.scroll(w.angleDelta.y, false)

            Rectangle { anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: it.containsMouse ? Theme.hover : "transparent"; Behavior on color { CAnim {} } }
            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                source: {
                    // Some apps pass "name?path=/dir"; resolve that to a file.
                    const i = it.modelData.icon;
                    if (i.indexOf("?path=") === -1) return i;
                    const [name, path] = i.split("?path=");
                    return `file://${path}/${name.slice(name.lastIndexOf("/") + 1)}`;
                }
                opacity: it.modelData.status === Status.Passive ? 0.5 : 1
            }
        }
    }

    IconButton {
        visible: SystemTray.items.values.length > 0
        icon: tray.collapsed ? "chevron-left" : "chevron-right"
        size: 13
        tip: tray.collapsed ? "Show tray icons" : "Hide tray icons"
        onClicked: Config.bar.trayCollapsed = !tray.collapsed
    }
}
