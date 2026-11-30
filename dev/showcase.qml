//@ pragma UseQApplication
//@ pragma Env QSG_RHI_BACKEND=vulkan
// Dev only: composes clean demo scenes for the website on one output, without taking focus.
// SCENE=desktop|launcher|capture|quick|notifs|power|settings|lock  OUT=<output>
// Must run from the project root (Quickshell resolves `qs.` imports from the entry file's folder);
// dev/shots.sh copies it there and drives every scene.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components
import qs.modules.bar
import qs.modules.overlay
import qs.modules.lock
import qs.modules.settings
import qs.modules.wallpaper
import qs.modules.notifications
import qs.modules.capture

ShellRoot {
    id: root
    readonly property string scene: Quickshell.env("SCENE")
    readonly property var scr: Quickshell.screens.find(s => s.name === Quickshell.env("OUT")) ?? Quickshell.screens[0]
    readonly property int barY: Number(Quickshell.env("BAR_Y") || 0)   // the bar's offset on this output

    FontLoader { source: Qt.resolvedUrl("assets/fonts/InterTight.ttf") }
    FontLoader { source: Qt.resolvedUrl("assets/fonts/Silkscreen-Regular.ttf") }
    FontLoader { source: Qt.resolvedUrl("assets/fonts/lucide.ttf") }
    Component.onCompleted: SystemStats.ref()

    // Ground: the wallpaper, with each popup where the shell would put it.
    PanelWindow {
        screen: root.scr
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        color: Theme.bg
        Builtin { anchors.fill: parent; name: "contour" }

        Loader {   // top right, under the bar
            x: parent.width - (item?.implicitWidth ?? 0) - 8
            y: root.barY + 48
            sourceComponent: ({ quick: quick, notifs: notifs })[root.scene] ?? null
        }
        Loader {   // centred
            anchors.centerIn: parent
            sourceComponent: ({ power: power, settings: settings })[root.scene] ?? null
        }
        Component { id: quick; QuickSettings {} }
        Component { id: notifs; NotificationCenter {} }
        Component { id: power; PowerMenu {} }
        Component { id: settings; Rectangle { width: 1120; height: 800; color: Theme.bg; border.color: Theme.line2; radius: 10; clip: true; SettingsView { anchors.fill: parent; anchors.margins: 1 } } }
        // Lock screen, full size.
        Loader {
            anchors.fill: parent
            active: root.scene === "lock"
            sourceComponent: LockSurface {
                lock: QtObject { property string buffer: "fathom12"; property string status: ""; property bool leaving: false; function submit() {} }
                preview: false
            }
        }
        // Desktop scenes: a popup laid out where the shell would put it.
        Loader {
            active: root.scene === "launcher"
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round((parent.height - (item?.implicitHeight ?? 0)) / 2.4)
            sourceComponent: Launcher {}
        }
        Loader {
            active: root.scene === "desktop" || root.scene === "capture"
            x: parent.width - (item?.implicitWidth ?? 0) - 8
            y: root.barY + 48
            sourceComponent: QuickSettings {}
        }
        Loader {
            active: root.scene === "desktop" || root.scene === "capture"
            anchors.horizontalCenter: parent.horizontalCenter   // under the clock, as in the shell
            y: root.barY + 48
            sourceComponent: CalendarPanel {}
        }
    }

    // Capture scene: the region selector over the demo desktop (selection is set by dev/shots.sh).
    property bool settled: false
    Timer { running: true; interval: 2500; onTriggered: root.settled = true }
    Loader {
        active: root.scene === "capture" && root.settled
        sourceComponent: Selector { modelData: root.scr }
    }

    // The real bar, over the ground.
    Loader {
        active: root.scene !== "lock"
        sourceComponent: Bar { modelData: root.scr; exclusionMode: ExclusionMode.Ignore }
    }
}
