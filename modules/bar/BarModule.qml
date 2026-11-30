import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.components

// One bar slot. `name` picks the module; unknown names render nothing.
Loader {
    id: mod
    property string name
    property var win
    Layout.alignment: Qt.AlignVCenter
    sourceComponent: ({
        launcher: launcher, workspaces: workspaces, window: windowTitle, clock: clock, media: media,
        tray: tray, resources: resources, network: network, audio: audio, mic: mic, battery: battery,
        notifications: notifications, quicksettings: quicksettings, power: power, keyboard: keyboard,
        clipboard: clipboard, screenshot: screenshot, caffeine: caffeine, weather: weather
    })[name] ?? null

    function popup(panel) { win.popup(panel, mod); }

    Component {
        id: launcher
        MouseArea {
            implicitWidth: Config.bar.showLogo ? markRow.implicitWidth + 16 : 30
            implicitHeight: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mod.popup("launcher")
            Rectangle { anchors.fill: parent; radius: height / 2; color: parent.containsMouse ? Theme.hover : "transparent"; Behavior on color { CAnim {} } }
            Row {
                id: markRow
                anchors.centerIn: parent
                spacing: 9
                Mark { visible: Config.bar.showLogo; hovered: parent.parent.containsMouse || Shell.panel === "launcher"; anchors.verticalCenter: parent.verticalCenter }
                Icon { visible: !Config.bar.showLogo; name: "layout-grid"; size: 15; color: parent.parent.containsMouse || Shell.panel === "launcher" ? Theme.accent : Theme.fg; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    Component { id: workspaces; Workspaces { output: mod.win.screen.name } }

    Component {
        id: windowTitle
        Item {
            readonly property var w: Compositor.focusedWindow
            readonly property bool here: w !== null && Compositor.workspaces.some(s => s.id === w.workspace_id && s.output === mod.win.screen.name)
            implicitWidth: here ? Math.min(row.implicitWidth, 360) : 0
            implicitHeight: 30
            clip: true
            Behavior on implicitWidth { Anim {} }
            Row {
                id: row
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9
                opacity: parent.here ? 1 : 0
                Behavior on opacity { Anim {} }
                Image {
                    readonly property var entry: parent.parent.w ? DesktopEntries.heuristicLookup(parent.parent.w.app_id) : null
                    source: entry ? Apps.iconFor(entry.icon) : ""
                    visible: source != ""
                    width: 16; height: 16
                    sourceSize: Qt.size(32, 32)
                    asynchronous: true
                    anchors.verticalCenter: parent.verticalCenter
                }
                T {
                    text: parent.parent.w?.title ?? ""
                    color: Theme.mute
                    width: Math.min(implicitWidth, 330)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    Component {
        id: clock
        MouseArea {
            implicitWidth: clockRow.implicitWidth + 20
            implicitHeight: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mod.popup("calendar")
            SystemClock { id: sc; precision: Config.general.showSeconds ? SystemClock.Seconds : SystemClock.Minutes }
            Rectangle { anchors.fill: parent; radius: height / 2; color: parent.containsMouse || Shell.panel === "calendar" ? Theme.hover : "transparent"; Behavior on color { CAnim {} } }
            Row {
                id: clockRow
                anchors.centerIn: parent
                spacing: 12
                Mono {
                    visible: Config.general.showDate
                    text: Qt.formatDate(sc.date, Config.general.dateFormat)
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    // (not `style`: Text already has a property by that name)
                    readonly property string look: Config.general.clockStyle
                    readonly property int weight: look === "bold" ? Font.Black : look === "sans" ? Font.Medium : Font.Normal
                    color: Theme.fg
                    text: Qt.formatTime(sc.date, (Config.general.clock24h ? "HH:mm" : "h:mm") + (Config.general.showSeconds ? ":ss" : "") + (Config.general.clock24h ? "" : " AP"))
                    font.family: look === "pixel" ? Theme.pixel : look === "mono" ? Theme.mono : Theme.sans
                    font.pixelSize: Theme.fs(Config.general.clockSize)
                    font.weight: weight
                    font.variableAxes: ({ wght: weight })
                    font.letterSpacing: look === "bold" ? -Config.general.clockSize * 0.04 : look === "mono" ? Config.general.clockSize * 0.04 : 0
                    renderType: Text.NativeRendering
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    Component {
        id: media
        MouseArea {
            readonly property var p: Media.active
            visible: p !== null
            implicitWidth: visible ? mediaRow.implicitWidth + 18 : 0
            implicitHeight: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: e => {
                if (e.button === Qt.MiddleButton) p.togglePlaying();
                else if (e.button === Qt.RightButton) p.next();
                else mod.popup("media");
            }
            Rectangle { anchors.fill: parent; radius: height / 2; color: parent.containsMouse || Shell.panel === "media" ? Theme.hover : "transparent"; Behavior on color { CAnim {} } }
            Row {
                id: mediaRow
                anchors.centerIn: parent
                spacing: 8
                Loader {
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property bool live: Config.visualizer.inBar && Spectrum.available && ((Media.active?.isPlaying ?? false) || !Config.visualizer.onlyWhilePlaying)
                    sourceComponent: live ? liveViz : staticBars
                    Component {
                        id: liveViz
                        Visualizer {
                            width: 28
                            height: 14
                            count: 7
                            style: Config.visualizer.barStyle
                            color: Theme.accent2
                            lineWidth: 1.4
                            gap: 1.5
                        }
                    }
                    Component {
                        id: staticBars
                        Row {
                            spacing: 2
                            Repeater {
                                model: [0.5, 1, 0.7]
                                Rectangle {
                                    required property real modelData
                                    width: 2
                                    height: 10 * modelData
                                    anchors.bottom: parent.bottom
                                    color: Media.active?.isPlaying ? Theme.accent2 : Theme.dim
                                }
                            }
                        }
                    }
                }
                T {
                    text: (p?.trackArtist ? p.trackArtist + "  —  " : "") + (p?.trackTitle ?? "")
                    color: Theme.mute
                    width: Math.min(implicitWidth, 240)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    Component { id: tray; Tray { win: mod.win } }

    Component {
        id: resources
        MouseArea {
            implicitWidth: resRow.implicitWidth + 18
            implicitHeight: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mod.popup("system")
            Component.onCompleted: SystemStats.ref()
            Component.onDestruction: SystemStats.unref()
            Rectangle { anchors.fill: parent; radius: height / 2; color: parent.containsMouse || Shell.panel === "system" ? Theme.hover : "transparent"; Behavior on color { CAnim {} } }
            Row {
                id: resRow
                anchors.centerIn: parent
                spacing: 10
                Rectangle {
                    width: 6; height: 6
                    anchors.verticalCenter: parent.verticalCenter
                    color: SystemStats.cpu > 0.85 ? Theme.danger : Theme.accent2
                }
                Mono { text: "CPU " + Math.round(SystemStats.cpu * 100).toString().padStart(2, " ") + "%"; anchors.verticalCenter: parent.verticalCenter }
                Sparkline {
                    visible: Config.graphs.inBar
                    width: 30; height: 14
                    anchors.verticalCenter: parent.verticalCenter
                    values: SystemStats.cpuHistory.slice(-20)
                    capacity: 20
                    color: Theme.accent2
                    lineWidth: 1.2
                    dot: false
                }
                Mono { text: "MEM " + Math.round(SystemStats.mem * 100) + "%"; anchors.verticalCenter: parent.verticalCenter }
                Sparkline {
                    visible: Config.graphs.inBar
                    width: 30; height: 14
                    anchors.verticalCenter: parent.verticalCenter
                    values: SystemStats.memHistory.slice(-20)
                    capacity: 20
                    color: Theme.accent
                    lineWidth: 1.2
                    dot: false
                }
            }
        }
    }

    Component {
        id: network
        IconButton {
            icon: Net.icon
            tip: Net.label
            tint: Net.online ? (Net.limited ? Theme.accent : Theme.fg) : Theme.dim
            onClicked: mod.popup("network")
        }
    }

    Component {
        id: audio
        IconButton {
            icon: Audio.icon(Audio.volume, Audio.muted)
            tip: Audio.nodeName(Audio.sink) + " · scroll to change"
            label: Audio.muted ? "" : Math.round(Audio.volume * 100) + ""
            tint: Audio.muted ? Theme.dim : Theme.fg
            onClicked: e => e.button === Qt.MiddleButton ? Audio.toggleMute() : mod.popup("quicksettings")
            onWheel: w => Audio.setVolume(Audio.volume + (w.angleDelta.y > 0 ? 0.02 : -0.02))
        }
    }

    Component {
        id: mic
        IconButton {
            visible: Audio.source !== null
            icon: Audio.micMuted ? "mic-off" : "mic"
            tip: Audio.micMuted ? "Microphone muted · click to unmute" : "Microphone · click to mute"
            tint: Audio.micMuted ? Theme.danger : Theme.fg
            onClicked: Audio.toggleMicMute()
            onWheel: w => Audio.setMicVolume(Audio.micVolume + (w.angleDelta.y > 0 ? 0.02 : -0.02))
        }
    }

    Component {
        id: battery
        IconButton {
            readonly property var d: UPower.displayDevice
            readonly property bool charging: d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.FullyCharged
            visible: d.isLaptopBattery
            icon: charging ? "battery-charging" : d.percentage < 0.15 ? "battery-warning" : d.percentage < 0.4 ? "battery-low" : d.percentage < 0.8 ? "battery-medium" : "battery-full"
            label: Math.round(d.percentage * 100) + "%"
            tint: !charging && d.percentage < 0.15 ? Theme.danger : Theme.fg
            onClicked: mod.popup("quicksettings")
        }
    }

    Component {
        id: notifications
        IconButton {
            icon: Config.notifications.dnd ? "bell-off" : !Notifs.seen ? "bell-dot" : "bell"
            tip: Config.notifications.dnd ? "Do not disturb · right-click to turn off" : "Notifications · right-click for do not disturb"
            tint: !Notifs.seen && !Config.notifications.dnd ? Theme.accent : Theme.fg
            active: Shell.panel === "notifications"
            onClicked: e => e.button === Qt.RightButton ? Notifs.toggleDnd() : mod.popup("notifications")
        }
    }

    Component {
        id: quicksettings
        IconButton { icon: "sliders-horizontal"; tip: "Quick settings"; active: Shell.panel === "quicksettings"; onClicked: mod.popup("quicksettings") }
    }
    Component {
        id: power
        IconButton { icon: "power"; tip: "Power"; active: Shell.panel === "power"; onClicked: mod.popup("power") }
    }
    Component {
        id: keyboard
        IconButton { visible: Compositor.keyboardLayout !== ""; icon: "keyboard"; label: Compositor.keyboardLayout.slice(0, 2); onClicked: Compositor.nextLayout() }
    }
    Component {
        id: clipboard
        IconButton { icon: "clipboard-list"; tip: "Clipboard history"; active: Shell.panel === "clipboard"; onClicked: mod.popup("clipboard") }
    }
    Component {
        id: screenshot
        IconButton { icon: "scan"; tip: "Screenshot · right-click for a region"; active: Shell.panel === "capture"; onClicked: e => e.button === Qt.RightButton ? Capture.take("region") : mod.popup("capture") }
    }
    Component {
        id: weather
        IconButton {
            Component.onCompleted: Weather.ref()
            Component.onDestruction: Weather.unref()
            visible: Weather.ready
            icon: Weather.icon
            label: Weather.deg(Weather.temp)
            tip: Weather.condition + " · " + Weather.place
            onClicked: mod.popup("calendar")
        }
    }

    Component {
        id: caffeine
        IconButton { icon: "zap"; tip: Session.caffeine ? "Staying awake" : "Stay awake"; active: Session.caffeine; onClicked: Session.caffeine = !Session.caffeine }
    }
}
