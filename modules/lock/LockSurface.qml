import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services
import qs.components
import qs.modules.wallpaper

// Options live in Config.lockScreen (Settings → Lock).
Item {
    id: s
    required property var lock
    property bool preview: false
    readonly property var c: Config.lockScreen
    readonly property bool centered: c.layout === "center"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle { anchors.fill: parent; color: Theme.bg }

    Item {
        id: wallLayer
        anchors.fill: parent
        visible: false
        Loader {
            anchors.fill: parent
            active: s.c.background === "wallpaper"
            readonly property string src: Config.wallpaper.source
            sourceComponent: src.startsWith("builtin:") ? builtinBg : pictureBg
            Component { id: builtinBg; Builtin { name: Config.wallpaper.source.slice(8) } }
            Component { id: pictureBg; Picture { path: Config.wallpaper.source.replace(/^~/, Quickshell.env("HOME")) } }
        }
    }
    MultiEffect {
        anchors.fill: parent
        visible: s.c.background === "wallpaper"
        source: wallLayer
        blurEnabled: s.c.blur > 0
        blur: s.c.blur
        blurMax: 64
        autoPaddingEnabled: false
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: s.c.background === "wallpaper" ? s.c.dim : 0 }

    Shape {
        anchors.fill: parent
        visible: s.c.glow
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: s.width * 0.85; centerY: 0; centerRadius: s.width * 0.55
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: Theme.alpha(Theme.accent, 0.12) }
                GradientStop { position: 1; color: "transparent" }
            }
            PathRectangle { width: s.width; height: s.height }
        }
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 0; centerY: s.height; centerRadius: s.width * 0.45
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: Theme.alpha(Theme.accent2, 0.07) }
                GradientStop { position: 1; color: "transparent" }
            }
            PathRectangle { width: s.width; height: s.height }
        }
    }
    Row {
        visible: s.c.grid
        anchors.fill: parent
        anchors.leftMargin: 56
        anchors.rightMargin: 56
        Repeater {
            model: 4
            Item {
                required property int index
                width: parent.width / 4
                height: parent.height
                Rectangle { width: 1; height: parent.height; color: Theme.line }
                Rectangle { visible: parent.index === 3; anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }
            }
        }
    }

    Loader {
        active: Config.visualizer.onLock && Spectrum.available
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 140
        opacity: 0.35
        sourceComponent: Visualizer { count: 64 }
    }

    Item {
        id: content
        anchors.fill: parent
        // Fade up on arrival; fade away on unlock, before the session lets go.
        opacity: 0
        Component.onCompleted: opacity = Qt.binding(() => s.lock.leaving ? 0 : 1)
        Behavior on opacity { NumberAnimation { duration: s.lock.leaving ? 380 : 600; easing.type: Easing.OutCubic } }

        Mono { x: 56 + 16; y: 32; text: "Fathom — " + (s.preview ? "Lock preview" : "Locked") }
        RowLayout {
            anchors.right: parent.right
            anchors.rightMargin: 56 + 16
            y: 32
            spacing: 10
            Rectangle {
                width: 6; height: 6
                color: s.lock.status === "wrong" ? Theme.danger : s.lock.status === "ok" ? Theme.accent : Theme.accent2
                Behavior on color { CAnim {} }
            }
            Mono { text: Quickshell.env("USER") }
        }

        ColumnLayout {
            id: stack
            x: s.centered ? (s.width - width) / 2 : 56 + 16
            y: s.centered ? (s.height - height) / 2 : s.height - height - 72
            spacing: 0

            Mono {
                visible: s.c.greeting !== ""
                Layout.alignment: s.centered ? Qt.AlignHCenter : Qt.AlignLeft
                text: s.c.greeting
                color: Theme.accent
                size: 12
                Layout.bottomMargin: 6
            }
            Mono {
                visible: s.c.date
                Layout.alignment: s.centered ? Qt.AlignHCenter : Qt.AlignLeft
                text: Qt.formatDate(clock.date, "dddd · d MMMM yyyy")
                size: 12
            }

            Item {
                id: clockBox
                // Padding gives the arrival blur room to spread; negative margins cancel it in the layout.
                readonly property real pad: 60
                Layout.alignment: s.centered ? Qt.AlignHCenter : Qt.AlignLeft
                Layout.margins: -pad
                implicitWidth: clockRow.implicitWidth + pad * 2
                implicitHeight: clockRow.implicitHeight + pad * 2
                layer.enabled: sharpen.running
                layer.effect: MultiEffect { blurEnabled: true; blur: clockBox.blurAmount; blurMax: 48 }
                property real blurAmount: 1
                NumberAnimation on blurAmount { id: sharpen; from: 1; to: 0; duration: Theme.motion ? 900 : 0; easing.type: Easing.OutCubic }

                readonly property string hh: Qt.formatTime(clock.date, Config.general.clock24h ? "HH" : "h")
                readonly property string mm: Qt.formatTime(clock.date, "mm")
                readonly property real px: Math.min(s.width * 0.16, 260) * s.c.clockScale

                Row {
                    id: clockRow
                    x: clockBox.pad
                    y: clockBox.pad
                    Repeater {
                        model: (clockBox.hh + ":" + clockBox.mm).split("")
                        Digit {
                            required property string modelData
                            required property int index
                            readonly property bool minutes: index > clockBox.hh.length
                            text: modelData
                            pixel: s.c.clockStyle === "pixel" || (s.c.clockStyle === "split" && minutes)
                            light: s.c.clockStyle === "light"
                            tint: s.c.clockStyle === "split" && minutes ? Theme.accent : Theme.fg
                            px: pixel ? clockBox.px * 0.72 : clockBox.px
                            extra: s.c.clockStyle === "split" && index === clockBox.hh.length ? clockBox.px * 0.1 : 0
                            anchors.bottom: parent.bottom
                        }
                    }
                }
            }

            // Password: the input is invisible; each typed character is a square.
            Item {
                id: pass
                Layout.alignment: s.centered ? Qt.AlignHCenter : Qt.AlignLeft
                Layout.topMargin: 22
                implicitWidth: Math.max(360, dots.implicitWidth + 64)
                implicitHeight: 48
                opacity: s.idle && s.c.idleHint ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
                Behavior on implicitWidth { Anim {} }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Theme.alpha(Theme.fg, 0.04)
                    border.width: 1
                    border.color: s.lock.status === "wrong" ? Theme.danger : s.lock.status === "ok" ? Theme.accent : input.activeFocus ? Theme.mute : Theme.line2
                    Behavior on border.color { CAnim {} }
                }
                Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; name: "lock"; size: 15; color: Theme.mute }
                T {
                    x: 46
                    anchors.verticalCenter: parent.verticalCenter
                    visible: s.lock.buffer === "" && s.shake === 0
                    text: s.lock.status === "checking" ? "Checking…" : "Password"
                    color: Theme.dim
                }
                Row {
                    id: dots
                    x: 46
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    transform: Translate { id: shakeX }
                    Repeater {
                        // While shaking, keep showing the squares that were just rejected.
                        model: s.shake > 0 ? s.lastLength : s.lock.buffer.length
                        Rectangle {
                            id: sq
                            required property int index
                            width: 9; height: 9; radius: 2
                            color: s.lock.status === "wrong" ? Theme.danger : s.lock.status === "ok" ? Theme.accent : Theme.fg
                            Behavior on color { CAnim {} }
                            scale: 0
                            Component.onCompleted: scale = 1
                            Behavior on scale { NumberAnimation { duration: Theme.motion ? 180 : 0; easing.type: Easing.OutBack } }
                            SequentialAnimation on opacity {
                                running: s.lock.status === "checking"
                                loops: Animation.Infinite
                                onRunningChanged: if (!running) sq.opacity = 1
                                PauseAnimation { duration: sq.index * 60 }
                                NumberAnimation { to: 0.25; duration: 260 }
                                NumberAnimation { to: 1; duration: 260 }
                            }
                        }
                    }
                }
                TextInput {
                    id: input
                    anchors.fill: parent
                    opacity: 0
                    echoMode: TextInput.Password
                    enabled: s.lock.status !== "checking" && s.lock.status !== "ok"
                    focus: true
                    text: s.lock.buffer
                    onTextChanged: { s.lock.buffer = text; if (text) s.lastLength = text.length; s.wake(); }
                    onAccepted: s.lock.submit()
                    Keys.onPressed: e => {
                        s.wake();
                        if (e.key === Qt.Key_Escape && s.preview) { Session.lockPreview = false; e.accepted = true; }
                    }
                    Component.onCompleted: forceActiveFocus()
                }
            }
            Mono {
                Layout.alignment: s.centered ? Qt.AlignHCenter : Qt.AlignLeft
                Layout.topMargin: 12
                text: s.lock.status === "wrong" ? "Wrong password" : s.lock.status === "error" ? "Authentication error"
                    : s.idle && s.c.idleHint ? "Type to unlock" : s.preview ? "Esc leaves the preview" : "Enter to unlock"
                color: s.lock.status === "wrong" || s.lock.status === "error" ? Theme.danger : Theme.dim
            }
        }

        Loader {
            active: s.c.media && Media.active !== null
            anchors.right: parent.right
            anchors.rightMargin: 56 + 16
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 72
            sourceComponent: Surface {
                implicitWidth: 380
                implicitHeight: 76
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12
                    Image {
                        source: Media.active?.trackArtUrl ?? ""
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        sourceSize: Qt.size(104, 104)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        T { text: Media.active?.trackTitle ?? ""; weight: Font.DemiBold; Layout.fillWidth: true }
                        T { text: Media.active?.trackArtist ?? ""; color: Theme.mute; size: 12; Layout.fillWidth: true }
                    }
                    IconButton { icon: "skip-back"; onClicked: Media.active.previous() }
                    IconButton { icon: Media.active?.isPlaying ? "pause" : "play"; onClicked: Media.active.togglePlaying() }
                    IconButton { icon: "skip-forward"; onClicked: Media.active.next() }
                }
            }
        }
    }

    // Idle: after a few quiet seconds the field fades and "Type to unlock" shows.
    property bool idle: false
    function wake() { idle = false; idleTimer.restart(); }
    Timer { id: idleTimer; running: true; interval: 8000; onTriggered: if (s.lock.buffer === "") s.idle = true }

    property int lastLength: 0
    property int shake: 0
    Connections {
        target: s.lock
        function onStatusChanged() {
            if (s.lock.status === "wrong") { s.shake = 1; shakeAnim.restart(); }
        }
    }
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: shakeX; property: "x"; to: -10; duration: 50 }
        NumberAnimation { target: shakeX; property: "x"; to: 9; duration: 70 }
        NumberAnimation { target: shakeX; property: "x"; to: -6; duration: 70 }
        NumberAnimation { target: shakeX; property: "x"; to: 3; duration: 60 }
        NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
        PauseAnimation { duration: 250 }
        ScriptAction { script: { s.shake = 0; s.lastLength = 0; } }
    }

    // Keep focus in the field whatever gets clicked; any click also wakes it.
    MouseArea { anchors.fill: parent; z: -1; onClicked: { input.forceActiveFocus(); s.wake(); } }
}
