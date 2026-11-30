import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

PanelWindow {
    id: bar
    required property ShellScreen modelData
    screen: modelData

    readonly property var layout: Config.barFor(modelData.name)
    readonly property bool atBottom: layout.position === "bottom"
    readonly property bool floating: Config.bar.floating
    readonly property int gap: floating ? Config.bar.margin : 0

    anchors { top: !bar.atBottom; bottom: bar.atBottom; left: true; right: true }
    margins { top: bar.atBottom ? 0 : bar.gap; bottom: bar.atBottom ? bar.gap : 0; left: bar.gap; right: bar.gap }
    implicitHeight: Config.bar.height
    exclusiveZone: Config.bar.height + (floating ? gap / 2 : 0)
    color: "transparent"
    WlrLayershell.namespace: "fathom-bar"
    // FATHOM_DEV_OVERLAY: dev screenshots only, so fullscreen windows don't hide the bar.
    WlrLayershell.layer: Quickshell.env("FATHOM_DEV_OVERLAY") ? WlrLayer.Overlay : WlrLayer.Top

    // "Caffeine": keep the screen awake while toggled on.
    IdleInhibitor { enabled: Session.caffeine; window: bar }

    BackgroundEffect.blurRegion: Theme.blur ? blurArea : null
    Region { id: blurArea; item: bg; radius: bg.radius }

    function popup(name, item) {
        const p = item.mapToItem(null, item.width / 2, 0);
        Shell.toggle(name, modelData.name, p.x + gap);
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        color: Theme.barBg
        radius: bar.floating ? Theme.radius : 0
        border.width: bar.floating ? 1 : 0
        border.color: Theme.line2
        Rectangle {
            visible: !bar.floating
            width: parent.width
            height: 1
            color: Theme.line
            y: bar.atBottom ? 0 : parent.height - 1
        }
    }

    component Section: RowLayout {
        property var names: []
        spacing: Config.bar.spacing
        Repeater {
            model: parent.names
            BarModule { required property string modelData; name: modelData; win: bar }
        }
    }

    Section {
        id: left
        names: bar.layout.left
        anchors.left: parent.left
        anchors.leftMargin: Config.bar.padding - 6
        anchors.verticalCenter: parent.verticalCenter
    }
    Section {
        names: bar.layout.center
        anchors.centerIn: parent
    }
    Section {
        names: bar.layout.right
        anchors.right: parent.right
        anchors.rightMargin: Config.bar.padding - 6
        anchors.verticalCenter: parent.verticalCenter
    }
}
