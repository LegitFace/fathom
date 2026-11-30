import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

ColumnLayout {
    id: page
    spacing: 0
    readonly property var l: Config.lockScreen

    SectionLabel { no: "A"; text: "Try it"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SRow {
        title: "Preview"
        desc: "The real lock screen and password check, on a normal overlay. Esc leaves."
        PillButton { text: "Preview"; icon: "lock"; solid: true; onClicked: Session.lockPreview = true }
    }

    SectionLabel { no: "B"; text: "Clock"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SChoice {
        section: "lock"; key: "clockStyle"
        title: "Style"
        desc: "Split: bold hours, minutes in the pixel face and the accent."
        options: [{ value: "bold", label: "Bold" }, { value: "light", label: "Light" }, { value: "pixel", label: "Pixel" }, { value: "split", label: "Split" }]
        current: page.l.clockStyle
        onPicked: v => page.l.clockStyle = v
    }
    SSlider { section: "lock"; key: "clockScale"; title: "Size"; value: page.l.clockScale; from: 0.5; to: 1.4; step: 0.05; decimals: 2; suffix: "×"; onMoved: v => page.l.clockScale = v }
    SChoice {
        section: "lock"; key: "layout"
        title: "Layout"
        options: [{ value: "corner", label: "Corner" }, { value: "center", label: "Center" }]
        current: page.l.layout
        onPicked: v => page.l.layout = v
    }
    SToggle { section: "lock"; key: "date"; title: "Date"; checked: page.l.date; onToggled: v => page.l.date = v }
    SText { section: "lock"; key: "greeting"; title: "Greeting"; desc: "A short line above the date. Empty hides it."; mono: false; placeholder: "Welcome back"; value: page.l.greeting; onCommitted: v => page.l.greeting = v }

    SectionLabel { no: "C"; text: "Background"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SChoice {
        section: "lock"; key: "background"
        title: "Background"
        options: [{ value: "theme", label: "Theme" }, { value: "wallpaper", label: "Wallpaper" }]
        current: page.l.background
        onPicked: v => page.l.background = v
    }
    SSlider { visible: page.l.background === "wallpaper"; section: "lock"; key: "blur"; title: "Blur"; value: page.l.blur; step: 0.05; decimals: 2; onMoved: v => page.l.blur = v }
    SSlider { visible: page.l.background === "wallpaper"; section: "lock"; key: "dim"; title: "Darken"; value: page.l.dim; to: 0.9; step: 0.05; decimals: 2; onMoved: v => page.l.dim = v }
    SToggle { section: "lock"; key: "glow"; title: "Accent glow"; checked: page.l.glow; onToggled: v => page.l.glow = v }
    SToggle { section: "lock"; key: "grid"; title: "Grid lines"; checked: page.l.grid; onToggled: v => page.l.grid = v }

    SectionLabel { no: "D"; text: "Extras"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SToggle { section: "lock"; key: "media"; title: "Media controls"; desc: "Track, play/pause and skip while locked."; checked: page.l.media; onToggled: v => page.l.media = v }
    SToggle { section: "visualizer"; key: "onLock"; title: "Visualizer"; desc: "Faint, along the bottom, while music plays."; checked: Config.visualizer.onLock; onToggled: v => Config.visualizer.onLock = v }
    SToggle { section: "lock"; key: "idleHint"; title: "Fade the field when idle"; desc: "After a few seconds, the field fades and \"Type to unlock\" shows."; checked: page.l.idleHint; onToggled: v => page.l.idleHint = v }

    SectionLabel { no: "E"; text: "Behaviour"; Layout.fillWidth: true; Layout.topMargin: 34; Layout.bottomMargin: 6 }
    SToggle { section: "general"; key: "lockOnStartup"; title: "Lock on startup"; desc: "Useful with autologin. Ignored in try mode."; checked: Config.general.lockOnStartup; onToggled: v => Config.general.lockOnStartup = v }
    SSlider { section: "general"; key: "idleLockMinutes"; title: "Lock when idle"; desc: "0 = never."; value: Config.general.idleLockMinutes; from: 0; to: 60; step: 1; suffix: " min"; onMoved: v => Config.general.idleLockMinutes = v }
    SToggle { section: "general"; key: "lockBeforeSuspend"; title: "Lock before suspend"; checked: Config.general.lockBeforeSuspend; onToggled: v => Config.general.lockBeforeSuspend = v }
}
