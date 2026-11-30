import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components

// Numbered index. Destructive entries need a second press
// within 4 s; number keys pick directly.
Surface {
    id: root
    implicitWidth: 480
    implicitHeight: col.implicitHeight + 48

    property int sel: 0
    property string armed: ""

    readonly property var items: [
        { id: "lock", icon: "lock", title: "Lock", hint: "Session stays open", run: () => Session.lock() },
        { id: "suspend", icon: "moon", title: "Suspend", hint: "Sleep to RAM", run: () => Session.suspend() },
        { id: "hibernate", icon: "hard-drive", title: "Hibernate", hint: "Sleep to disk", run: () => Session.hibernate(), hidden: !Session.canHibernate },
        { id: "logout", icon: "log-out", title: "Log out", hint: "Quit " + (Compositor.name === "hyprland" ? "Hyprland" : "niri"), run: () => Session.logout(), confirm: true },
        { id: "reboot", icon: "refresh-cw", title: "Reboot", hint: "Restart the machine", run: () => Session.reboot(), confirm: true },
        { id: "poweroff", icon: "power", title: "Shut down", hint: "Power off", run: () => Session.poweroff(), confirm: true },
        { id: "exit", icon: "x", title: "Exit Fathom", hint: "Back to your previous shell", run: () => Quickshell.execDetached(["kill", String(Quickshell.processId)]), hidden: !Config.tryMode }
    ].filter(i => !i.hidden)

    function pick(i) {
        const it = items[i];
        if (!it) return;
        if (it.confirm && armed !== it.id) {
            armed = it.id;
            disarm.restart();
            return;
        }
        Shell.close();
        it.run();
    }

    Timer { id: disarm; interval: 4000; onTriggered: root.armed = "" }

    FileView { id: uptime; path: "/proc/uptime" }
    readonly property string up: {
        const s = Number(uptime.text().split(" ")[0]);
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return (d ? d + "d " : "") + h + "h " + m + "m";
    }

    Item {
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Down || e.key === Qt.Key_J) root.sel = Math.min(root.items.length - 1, root.sel + 1);
            else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) root.sel = Math.max(0, root.sel - 1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.pick(root.sel);
            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { root.sel = e.key - Qt.Key_1; root.pick(root.sel); }
            else return;
            e.accepted = true;
        }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 24
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 14
            Mono { text: Quickshell.env("USER") + " — Session"; color: Theme.fg }
            Item { Layout.fillWidth: true }
            Rectangle { width: 6; height: 6; color: Theme.accent2 }
            Mono { text: "Up " + root.up }
        }
        Divider {}

        Repeater {
            model: root.items
            ListRow {
                id: row
                required property var modelData
                required property int index
                readonly property bool isArmed: root.armed === modelData.id
                Layout.fillWidth: true
                implicitHeight: 58
                selected: root.sel === index
                accent: isArmed || modelData.confirm ? Theme.danger : Theme.accent
                pad: 14
                onClicked: root.pick(index)
                onContainsMouseChanged: if (containsMouse) root.sel = index
                Rise { index: row.index + 1 }

                Mono { id: n; x: 4; anchors.verticalCenter: parent.verticalCenter; text: String(row.index + 1).padStart(2, "0"); color: row.hot ? row.accent : Theme.dim; width: 34 }
                T {
                    id: title
                    anchors.left: n.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.isArmed ? "Press again to " + row.modelData.title.toLowerCase() : row.modelData.title
                    size: 22
                    weight: Font.Bold
                    font.letterSpacing: -0.8
                    color: row.isArmed ? Theme.danger : row.hot ? Theme.fg : Theme.alpha(Theme.fg, 0.82)
                }
                Mono {
                    anchors.right: ic.left
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.hint
                    color: Theme.dim
                    visible: !row.isArmed
                }
                Icon {
                    id: ic
                    anchors.right: parent.right
                    anchors.rightMargin: 16 + (row.hot ? row.pad : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    name: row.modelData.icon
                    size: 18
                    color: row.hot ? row.accent : Theme.mute
                    rotation: row.hot ? -8 : 0
                    Behavior on rotation { Anim {} }
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    height: 2
                    color: Theme.danger
                    width: row.isArmed ? 0 : parent.width
                    visible: row.isArmed
                    NumberAnimation on width { running: row.isArmed; from: row.width; to: 0; duration: 4000 }
                }
            }
        }
    }
}
