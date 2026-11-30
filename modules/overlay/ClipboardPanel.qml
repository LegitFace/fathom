import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Surface {
    id: root
    implicitWidth: 560
    implicitHeight: col.implicitHeight + 2

    property string query: ""
    property int sel: 0
    readonly property var items: Clipboard.entries.filter(e => !query || e.toLowerCase().indexOf(query.toLowerCase()) !== -1)
    onItemsChanged: sel = Math.min(sel, Math.max(0, items.length - 1))

    function pick(i) {
        if (!items[i]) return;
        Clipboard.copy(items[i]);
        Shell.close();
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 1
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            spacing: 10
            Field {
                Layout.fillWidth: true
                icon: "clipboard-list"
                placeholder: "Search clipboard history"
                onTextChanged: root.query = text
                Component.onCompleted: input.forceActiveFocus()
                onAccepted: root.pick(root.sel)
                onKeyPressed: e => {
                    if (e.key === Qt.Key_Down) root.sel = Math.min(root.items.length - 1, root.sel + 1);
                    else if (e.key === Qt.Key_Up) root.sel = Math.max(0, root.sel - 1);
                    else if (e.key === Qt.Key_Delete) Clipboard.remove(root.items[root.sel]);
                    else return;
                    e.accepted = true;
                }
            }
            IconButton { icon: "trash-2"; size: 14; onClicked: Clipboard.clear() }
        }
        Divider {}

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            implicitHeight: Math.min(count, 8) * 50
            clip: true
            model: root.items
            currentIndex: root.sel
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            delegate: ListRow {
                id: row
                required property string modelData
                required property int index
                width: list.width
                height: 50
                selected: index === root.sel
                lineBelow: index < list.count - 1
                onClicked: root.pick(index)
                onContainsMouseChanged: if (containsMouse) root.sel = index
                Mono { id: n; x: 8; anchors.verticalCenter: parent.verticalCenter; text: String(row.index + 1).padStart(2, "0"); color: row.hot ? Theme.accent : Theme.dim; width: 30 }
                T {
                    anchors.left: n.right
                    anchors.right: parent.right
                    anchors.rightMargin: 40
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.replace(/\s+/g, " ").trim()
                    font.family: /[{};=<>]|^\s{2,}/.test(row.modelData) ? Theme.mono : Theme.sans
                    color: row.hot ? Theme.fg : Theme.alpha(Theme.fg, 0.8)
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 4 + (row.hot ? row.pad : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "x"
                    size: 12
                    visible: row.hot
                    onClicked: Clipboard.remove(row.modelData)
                }
            }
        }
        T {
            visible: list.count === 0
            Layout.margins: 22
            text: !Clipboard.enabled ? "Clipboard history is off (Settings → General)" : Clipboard.entries.length ? "No matches" : "Copy some text and it shows up here"
            color: Theme.dim
        }
        Divider {}
        Mono { Layout.margins: 12; Layout.leftMargin: 22; text: "↵ Copy   ⌦ Remove   Text only · kept in memory"; color: Theme.dim; size: 9.5 }
    }
}
