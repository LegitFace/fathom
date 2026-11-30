import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

// Central control panel. Every control writes straight into Config, which saves
// to disk and re-themes the whole shell live. Hosted by SettingsWindow.
Item {
    id: win
    implicitWidth: 1040
    implicitHeight: 740

    readonly property var pages: [
        { id: "appearance", title: "Appearance", tag: "look" },
        { id: "wallpaper", title: "Wallpaper", tag: "desk" },
        { id: "visuals", title: "Visuals", tag: "live" },
        { id: "apps", title: "App themes", tag: "colours" },
        { id: "lock", title: "Lock", tag: "safe" },
        { id: "bar", title: "Bar", tag: "layout" },
        { id: "workspaces", title: "Workspaces", tag: "spaces" },
        { id: "launcher", title: "Launcher", tag: "search" },
        { id: "notifications", title: "Notifications", tag: "quiet" },
        { id: "windows", title: "Windows", tag: "borders" },
        { id: "shortcuts", title: "Shortcuts", tag: "keys" },
        { id: "general", title: "General", tag: "system" },
        { id: "config", title: "Config", tag: "files" }
    ]
    readonly property var page: pages.find(p => p.id === Shell.settingsPage) ?? pages[0]

    function componentFor(id) {
        return ({
                        appearance: appearance, wallpaper: wallpaperPage, visuals: visualsPage, apps: appsPage, lock: lockPage, bar: bar, workspaces: workspaces, launcher: launcher, notifications: notifications,
                        windows: windows, shortcuts: shortcuts, general: general, config: configPage
                    })[id];
    }

    property string query: ""
    readonly property var results: {
        const words = query.toLowerCase().split(/\s+/).filter(w => w);
        if (!words.length) return [];
        return Shell.settingsIndex.filter(e => {
            const hay = (e.title + " " + e.desc + " " + e.pageTitle).toLowerCase();
            return words.every(w => hay.indexOf(w) !== -1);
        }).slice(0, 40);
    }
    onQueryChanged: if (query && !Shell.settingsIndex.length) buildIndex()
    // Build each page once, off-screen, and collect its rows. Cached in Shell for the session.
    function buildIndex() {
        const out = [];
        const walk = (item, page) => {
            if (!item) return;
            if (item.objectName === "srow" && item.title && item.visible !== undefined)
                out.push({ page: page.id, pageTitle: page.title, title: item.title, desc: item.desc || "" });
            for (const c of item.children) walk(c, page);
        };
        for (const page of pages) {
            const obj = componentFor(page.id).createObject(indexHost, { width: 800 });
            if (!obj) continue;
            walk(obj, page);
            obj.destroy();
        }
        Shell.settingsIndex = out;
    }
    function jump(entry) {
        query = "";
        search.text = "";
        Shell.settingsPage = entry.page;
        Qt.callLater(() => {
            const find = item => {
                if (!item) return null;
                if (item.objectName === "srow" && item.title === entry.title) return item;
                for (const c of item.children) { const f = find(c); if (f) return f; }
                return null;
            };
            const row = find(pageLoader.item);
            if (!row) return;
            const y = row.mapToItem(content, 0, 0).y;
            flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, y - flick.height / 3));
            row.highlight();
        });
    }

    readonly property var a: Config.appearance
    readonly property var b: Config.bar
    readonly property var g: Config.general

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Shell.settingsOpen = false

        Glow { anchors.fill: parent; radius: 0 }
        Item { id: indexHost; visible: false }

        Rectangle {
            id: side
            width: 236
            height: parent.height
            color: Theme.bg2
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.line }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 2
                RowLayout {
                    spacing: 10
                    Layout.bottomMargin: 18
                    Mark { implicitWidth: 22; implicitHeight: 22 }
                    T { text: "FATHOM"; size: 14; weight: Font.ExtraBold; font.letterSpacing: 2 }
                }
                Field {
                    id: search
                    Layout.fillWidth: true
                    Layout.bottomMargin: 14
                    implicitHeight: 34
                    icon: "search"
                    placeholder: "Search settings"
                    onTextChanged: win.query = text.trim()
                    onAccepted: if (win.results.length) win.jump(win.results[0])
                    onKeyPressed: e => { if (e.key === Qt.Key_Escape && text) { text = ""; e.accepted = true; } }
                }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: navCol.implicitHeight
                    Rectangle {
                        id: navPill
                        readonly property Item target: navRep.count > win.pages.indexOf(win.page) ? navRep.itemAt(win.pages.indexOf(win.page)) : null
                        width: parent.width
                        height: 36
                        radius: height / 2
                        color: Theme.hover
                        border.width: 1
                        border.color: Theme.line
                        y: target ? target.y : 0
                        Behavior on y { Anim { duration: Theme.slow; easing.bezierCurve: Theme.enter } }
                    }
                ColumnLayout {
                    id: navCol
                    width: parent.width
                    spacing: 2
                Repeater {
                    id: navRep
                    model: win.pages
                    MouseArea {
                        required property var modelData
                        required property int index
                        readonly property bool on: win.page.id === modelData.id
                        Layout.fillWidth: true
                        implicitHeight: 36
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Shell.settingsPage = modelData.id
                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: parent.containsMouse && !parent.on ? Theme.alpha(Theme.fg, 0.03) : "transparent"
                            Behavior on color { CAnim {} }
                        }
                        Mono {
                            id: no
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: String(parent.index + 1).padStart(2, "0")
                            color: parent.on ? Theme.accent : Theme.dim
                            size: 9.5
                        }
                        T {
                            anchors.left: no.right
                            anchors.leftMargin: 12 + (parent.containsMouse && !parent.on ? 4 : 0)
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData.title
                            size: 13.5
                            weight: Font.Medium
                            color: parent.on || parent.containsMouse ? Theme.fg : Theme.mute
                            Behavior on anchors.leftMargin { Anim {} }
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4; height: 4
                            color: Theme.accent
                            scale: parent.on ? 1 : 0
                            Behavior on scale { Anim {} }
                        }
                    }
                }
                }
                }
                Item { Layout.fillHeight: true }
                Mono { text: Config.tryMode ? "Try mode" : "Live"; color: Config.tryMode ? Theme.accent : Theme.accent2 }
                Mono { text: Config.path; color: Theme.dim; size: 8.5; Layout.fillWidth: true; elide: Text.ElideMiddle }
            }
        }

        Flickable {
            id: flick
            anchors.left: side.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            contentHeight: content.implicitHeight + 80
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Connections { target: Shell; function onSettingsPageChanged() { flick.contentY = 0; } }
            SmoothScroll { flick: flick }
            Component.onCompleted: if (Quickshell.env("FATHOM_DEV")) Shell.dev.flick = flick

            ColumnLayout {
                id: content
                x: 48
                y: 40
                width: flick.width - 96
                spacing: 0

                RowLayout {
                    visible: win.query === ""
                    Layout.fillWidth: true
                    Layout.bottomMargin: 26
                    spacing: 18
                    Rise { id: headRise }
                    Connections { target: Shell; function onSettingsPageChanged() { headRise.play(); } }
                    Mono { text: String(win.pages.indexOf(win.page) + 1).padStart(2, "0") + " /"; Layout.alignment: Qt.AlignTop; Layout.topMargin: 12 }
                    T { text: win.page.title; size: 52; weight: Font.ExtraBold; font.letterSpacing: -1.8 }
                    Text {
                        text: win.page.tag
                        font.family: Theme.pixel
                        font.pixelSize: Theme.fs(20)
                        color: Theme.accent
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 10
                    }
                    Item { Layout.fillWidth: true }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line2 }

                Loader {
                    id: pageLoader
                    Layout.fillWidth: true
                    visible: win.query === ""
                    sourceComponent: win.componentFor(win.page.id)
                }

                // Search results replace the page while there's a query.
                ColumnLayout {
                    visible: win.query !== ""
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    spacing: 0
                    Mono { text: win.results.length + (win.results.length === 1 ? " match" : " matches") + " for “" + win.query + "”"; Layout.bottomMargin: 10 }
                    Repeater {
                        model: win.results
                        ListRow {
                            id: hit
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: 58
                            onClicked: win.jump(modelData)
                            Rise { index: hit.index }
                            Mono { id: pg; x: 6; width: 110; anchors.verticalCenter: parent.verticalCenter; text: hit.modelData.pageTitle; color: hit.hot ? Theme.accent : Theme.dim; size: 9.5 }
                            Column {
                                anchors.left: pg.right
                                anchors.right: parent.right
                                anchors.rightMargin: 40
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                T { width: parent.width; text: hit.modelData.title; size: 13.5; weight: Font.Medium }
                                T { width: parent.width; text: hit.modelData.desc; visible: text !== ""; color: Theme.mute; size: 11.5 }
                            }
                            Icon { anchors.right: parent.right; anchors.rightMargin: 14 + (hit.hot ? hit.pad : 0); anchors.verticalCenter: parent.verticalCenter; name: "arrow-up-right"; size: 14; color: hit.hot ? Theme.accent : Theme.dim }
                        }
                    }
                    T { visible: win.results.length === 0; text: "Nothing matches. Try another word."; color: Theme.dim; Layout.topMargin: 6 }
                }
            }
        }
    }

    component Heading: SectionLabel {
        id: hd
        Layout.fillWidth: true
        Layout.topMargin: 34
        Layout.bottomMargin: 6
        Rise { index: hd.parent ? Array.prototype.indexOf.call(hd.parent.children, hd) : 0 }
    }

    // ---------------------------------------------------------------- Appearance
    Component {
        id: appearance
        ColumnLayout {
            spacing: 0
            Heading { no: "A"; text: "Theme" }
            T {
                Layout.fillWidth: true
                Layout.bottomMargin: 12
                text: "Colour presets. Each one sets the background and two accents that work together; the cards preview your current built-in wallpaper style in its colours."
                color: Theme.mute
                size: 12.5
                wrapMode: Text.Wrap
            }
            PresetPicker { Layout.fillWidth: true; Layout.bottomMargin: 10 }
            SChoice {
                section: "appearance"; key: "mode"
                title: "Mode"
                desc: "Auto switches by time of day."
                options: [{ value: "dark", label: "Dark" }, { value: "light", label: "Light" }, { value: "auto", label: "Auto" }]
                current: win.a.mode
                onPicked: v => win.a.mode = v
            }
            SSlider { section: "appearance"; key: "lightFrom"; visible: win.a.mode === "auto"; title: "Light from"; value: win.a.lightFrom; from: 0; to: 23; step: 1; suffix: ":00"; onMoved: v => win.a.lightFrom = v }
            SSlider { section: "appearance"; key: "darkFrom"; visible: win.a.mode === "auto"; title: "Dark from"; value: win.a.darkFrom; from: 0; to: 23; step: 1; suffix: ":00"; onMoved: v => win.a.darkFrom = v }

            Heading { no: "B"; text: "Custom colours" }
            T { Layout.fillWidth: true; Layout.bottomMargin: 6; text: "Optional overrides on top of the preset. Picking a preset clears them."; color: Theme.mute; size: 12.5; wrapMode: Text.Wrap }
            SColor { section: "appearance"; key: "accent"; title: "Accent"; desc: "Highlights, active states, focus ring."; value: win.a.accent; fallback: Theme.accent; onPicked: v => win.a.accent = v }
            SColor { section: "appearance"; key: "accent2"; title: "Secondary accent"; desc: "Status dots, media, success."; value: win.a.accent2; fallback: Theme.accent2; onPicked: v => win.a.accent2 = v }
            SColor { section: "appearance"; key: "background"; title: "Background"; value: win.a.background; fallback: Theme.bg; presets: ["#050506", "#000000", "#0b0d10", "#101014", "#f3f3f0"]; onPicked: v => win.a.background = v }
            SColor { section: "appearance"; key: "foreground"; title: "Text"; value: win.a.foreground; fallback: Theme.fg; presets: ["#f3f3f0", "#ffffff", "#d6d6d3", "#0c0c0f"]; onPicked: v => win.a.foreground = v }

            Heading { no: "C"; text: "Type" }
            SText { section: "appearance"; key: "fontSans"; title: "Sans"; desc: "Body and titles."; value: win.a.fontSans; mono: false; onCommitted: v => win.a.fontSans = v }
            SText { section: "appearance"; key: "fontMono"; title: "Mono"; desc: "Labels, figures, the uppercase tags."; value: win.a.fontMono; onCommitted: v => win.a.fontMono = v }
            SText { section: "appearance"; key: "fontPixel"; title: "Pixel"; desc: "Accent words."; value: win.a.fontPixel; onCommitted: v => win.a.fontPixel = v }
            SSlider { section: "appearance"; key: "fontScale"; title: "Text scale"; value: win.a.fontScale; from: 0.8; to: 1.4; step: 0.05; decimals: 2; suffix: "×"; onMoved: v => win.a.fontScale = v }

            Heading { no: "D"; text: "Surfaces" }
            SSlider { section: "appearance"; key: "radius"; title: "Corner radius"; desc: "Panels and cards. Pills stay round."; value: win.a.radius; from: 0; to: 28; step: 1; suffix: "px"; onMoved: v => win.a.radius = v }
            SSlider { section: "appearance"; key: "panelOpacity"; title: "Panel opacity"; value: win.a.panelOpacity; from: 0.5; to: 1; step: 0.01; decimals: 2; onMoved: v => win.a.panelOpacity = v }
            SSlider { section: "appearance"; key: "panelGlow"; title: "Panel glow"; desc: "A soft light in your accents inside popups, notifications and this window."; value: win.a.panelGlow; from: 0; to: 1.5; step: 0.05; decimals: 2; onMoved: v => win.a.panelGlow = v }
            SSlider { section: "appearance"; key: "barOpacity"; title: "Bar opacity"; value: win.a.barOpacity; from: 0; to: 1; step: 0.01; decimals: 2; onMoved: v => win.a.barOpacity = v }
            SToggle { section: "appearance"; key: "blur"; title: "Background blur"; desc: "Asks the compositor to blur behind the bar and popups (ext-background-effect)."; checked: win.a.blur; onToggled: v => win.a.blur = v }
            SToggle { visible: win.a.blur; section: "appearance"; key: "blurWindows"; title: "Blur the windows behind"; desc: "Off: only the wallpaper shows through (cheaper). Applied through the compositor, so Windows → Manage decorations must be on."; checked: win.a.blurWindows; onToggled: v => win.a.blurWindows = v }
            SToggle { section: "appearance"; key: "shadows"; title: "Shadows"; checked: win.a.shadows; onToggled: v => win.a.shadows = v }
            SToggle { section: "appearance"; key: "borders"; title: "Hairline borders"; checked: win.a.borders; onToggled: v => win.a.borders = v }

            Heading { no: "E"; text: "Motion" }
            SSlider { section: "appearance"; key: "animationSpeed"; title: "Animation speed"; value: win.a.animationSpeed; from: 0.5; to: 2; step: 0.1; decimals: 1; suffix: "×"; onMoved: v => win.a.animationSpeed = v }
            SToggle { section: "appearance"; key: "reducedMotion"; title: "Reduce motion"; desc: "Turns every transition off."; checked: win.a.reducedMotion; onToggled: v => win.a.reducedMotion = v }

        }
    }

    Component {
        id: appsPage
        ColumnLayout {
            spacing: 0
            Heading { no: "A"; text: "Desktop" }
            T {
                Layout.fillWidth: true
                Layout.bottomMargin: 12
                wrapMode: Text.Wrap
                text: "Each app picks up your palette and dark/light mode. Only colours change, and turning one off restores what was there before."
                color: Theme.mute
                size: 12.5
            }
            SToggle { section: "apps"; key: "gtk"; title: "GTK apps"; desc: "Files, settings and other GTK apps, plus their dark/light preference. Applies when they restart. Off restores your gtk.css."; checked: Config.apps.gtk; onToggled: v => Config.apps.gtk = v }
            SToggle { section: "apps"; key: "qt"; title: "Qt apps"; desc: "Dolphin, Kate, qBittorrent and other Qt apps, through qt5ct / qt6ct (needs QT_QPA_PLATFORMTHEME set to one of them). Applies when they restart."; checked: Config.apps.qt; onToggled: v => Config.apps.qt = v }
            Heading { no: "B"; text: "Terminals" }
            SToggle { section: "apps"; key: "ghostty"; title: "Ghostty"; desc: "Terminal colours, updated live. Off restores your theme line."; checked: Config.apps.ghostty; onToggled: v => Config.apps.ghostty = v }
            SToggle { section: "apps"; key: "kitty"; title: "Kitty"; desc: "Updated live. Off removes the include from kitty.conf."; checked: Config.apps.kitty; onToggled: v => Config.apps.kitty = v }
            SToggle { section: "apps"; key: "alacritty"; title: "Alacritty"; desc: "Updated live, as the last import. Colours set directly in alacritty.toml still win."; checked: Config.apps.alacritty; onToggled: v => Config.apps.alacritty = v }
            SToggle { section: "apps"; key: "foot"; title: "Foot"; desc: "New windows. Off removes the include from foot.ini."; checked: Config.apps.foot; onToggled: v => Config.apps.foot = v }
            SToggle { section: "apps"; key: "wezterm"; title: "WezTerm"; desc: "Adds a Fathom colour scheme; pick it with  config.color_scheme = \"Fathom\"."; checked: Config.apps.wezterm; onToggled: v => Config.apps.wezterm = v }
            Heading { no: "C"; text: "Apps" }
            SToggle { section: "apps"; key: "zen"; title: "Zen"; desc: "The browser's accent colour, from its next start."; checked: Config.apps.zen; onToggled: v => Config.apps.zen = v }
            SToggle { section: "apps"; key: "discord"; title: "Discord"; desc: "Adds Fathom and Fathom AMOLED (pure black) themes to Vencord and Vesktop: switch one on in their Themes settings. Colours only, updated live. Off removes them."; checked: Config.apps.discord; onToggled: v => Config.apps.discord = v }
            SToggle { section: "apps"; key: "btop"; title: "btop"; desc: "The system monitor, updated live. Off restores your theme."; checked: Config.apps.btop; onToggled: v => Config.apps.btop = v }
            SToggle { section: "apps"; key: "fuzzel"; title: "Fuzzel"; desc: "The launcher, from its next open. Off removes the include."; checked: Config.apps.fuzzel; onToggled: v => Config.apps.fuzzel = v }
            Heading { no: "D"; text: "Editors" }
            SToggle { section: "apps"; key: "neovim"; title: "Neovim"; desc: "Selected automatically with LazyVim, and updated live in open editors. Otherwise adds :colorscheme fathom to pick."; checked: Config.apps.neovim; onToggled: v => Config.apps.neovim = v }
            SToggle { section: "apps"; key: "helix"; title: "Helix"; desc: "Sets theme = \"fathom\" and reloads open editors. Off restores your theme."; checked: Config.apps.helix; onToggled: v => Config.apps.helix = v }
            SToggle { section: "apps"; key: "zed"; title: "Zed"; desc: "Adds a Fathom theme; pick it in the theme selector."; checked: Config.apps.zed; onToggled: v => Config.apps.zed = v }
            Heading { no: "E"; text: "Spotify" }
            SRow {
                title: "Spotify"
                desc: AppThemes.spotifyStatus || "Through Spicetify. Applying restarts Spotify; Restore puts your previous theme back."
                RowLayout {
                    spacing: 6
                    PillButton { text: "Restore"; onClicked: AppThemes.restoreSpotify() }
                    PillButton { text: "Apply"; solid: true; onClicked: AppThemes.applySpotify() }
                }
            }
        }
    }

    Component { id: wallpaperPage; WallpaperPage {} }
    Component { id: visualsPage; VisualsPage {} }
    Component { id: lockPage; LockPage {} }

    // ---------------------------------------------------------------- Bar
    Component {
        id: bar
        ColumnLayout {
            id: barPage
            spacing: 0
            property string output: ""      // "" = all monitors
            readonly property var mon: output ? (win.b.monitors[output] ?? {}) : null

            Heading { no: "A"; text: "Monitor" }
            SChoice {
                title: "Editing"
                desc: "Pick a monitor to override its bar; everything else follows the global layout."
                options: [{ value: "", label: "All" }].concat(Quickshell.screens.map(s => ({ value: s.name, label: s.name })))
                current: barPage.output
                onPicked: v => barPage.output = v
            }
            SToggle {
                visible: barPage.output !== ""
                title: "Show a bar on " + barPage.output
                checked: barPage.mon?.enabled ?? true
                onToggled: v => Config.setMonitor(barPage.output, "enabled", v ? undefined : false)
            }

            Heading { no: "B"; text: "Placement" }
            SChoice {
                section: barPage.output ? "" : "bar"; key: "position"
                title: "Position"
                options: [{ value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }].concat(barPage.output ? [{ value: "inherit", label: "Global" }] : [])
                current: barPage.output ? (barPage.mon?.position ?? "inherit") : win.b.position
                onPicked: v => barPage.output ? Config.setMonitor(barPage.output, "position", v === "inherit" ? undefined : v) : win.b.position = v
            }
            SToggle { section: "bar"; key: "floating"; visible: !barPage.output; title: "Floating"; desc: "Detached from the edge, rounded, with a hairline frame."; checked: win.b.floating; onToggled: v => win.b.floating = v }
            SSlider { section: "bar"; key: "height"; visible: !barPage.output; title: "Height"; value: win.b.height; from: 28; to: 64; step: 1; suffix: "px"; onMoved: v => win.b.height = v }
            SSlider { section: "bar"; key: "margin"; visible: !barPage.output && win.b.floating; title: "Edge margin"; value: win.b.margin; from: 0; to: 32; step: 1; suffix: "px"; onMoved: v => win.b.margin = v }
            SSlider { section: "bar"; key: "padding"; visible: !barPage.output; title: "Side padding"; value: win.b.padding; from: 0; to: 48; step: 1; suffix: "px"; onMoved: v => win.b.padding = v }
            SSlider { section: "bar"; key: "spacing"; visible: !barPage.output; title: "Module spacing"; value: win.b.spacing; from: 0; to: 24; step: 1; suffix: "px"; onMoved: v => win.b.spacing = v }

            Heading { no: "C"; text: "Modules" }
            SToggle {
                visible: barPage.output !== ""
                title: "Custom modules on " + barPage.output
                checked: barPage.mon?.left !== undefined
                onToggled: v => {
                    for (const s of ["left", "center", "right"])
                        Config.setMonitor(barPage.output, s, v ? Array.from(win.b[s]) : undefined);
                }
            }
            ModuleEditor {
                Layout.fillWidth: true
                Layout.topMargin: 14
                visible: !barPage.output || barPage.mon?.left !== undefined
                layout: barPage.output && barPage.mon?.left !== undefined ? Config.barFor(barPage.output) : { left: win.b.left, center: win.b.center, right: win.b.right }
                onEdited: l => {
                    for (const s of ["left", "center", "right"]) {
                        if (barPage.output) Config.setMonitor(barPage.output, s, l[s]);
                        else win.b[s] = l[s];
                    }
                }
            }
            SToggle { section: "bar"; key: "showLogo"; title: "Logo on the launcher button"; checked: win.b.showLogo; onToggled: v => win.b.showLogo = v }
        }
    }

    // ---------------------------------------------------------------- Workspaces
    Component {
        id: workspaces
        ColumnLayout {
            spacing: 0
            readonly property var w: Config.workspaces
            Heading { no: "A"; text: "Indicator" }
            SChoice {
                section: "workspaces"; key: "style"
                title: "Style"
                desc: "Numbers and names get the sliding pill; dots are compact squares."
                options: [{ value: "numbers", label: "01 02" }, { value: "names", label: "Names" }, { value: "dots", label: "Dots" }]
                current: parent.w.style
                onPicked: v => parent.w.style = v
            }
            SToggle { section: "workspaces"; key: "allOutputs"; title: "Every monitor's workspaces on each bar"; checked: parent.w.allOutputs; onToggled: v => parent.w.allOutputs = v }
            Heading { no: "B"; text: "Labels" }
            T { text: "Custom label per workspace index (blank = number or compositor name)."; color: Theme.mute; size: 12; Layout.bottomMargin: 6 }
            Repeater {
                model: 9
                SText {
                    required property int index
                    title: "Workspace " + (index + 1)
                    fieldWidth: 160
                    value: Config.workspaces.labels[index + 1] ?? ""
                    placeholder: String(index + 1).padStart(2, "0")
                    onCommitted: v => {
                        const l = Object.assign({}, Config.workspaces.labels);
                        if (v) l[index + 1] = v; else delete l[index + 1];
                        Config.workspaces.labels = l;
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- Launcher
    Component {
        id: launcher
        ColumnLayout {
            spacing: 0
            readonly property var l: Config.launcher
            Heading { no: "A"; text: "Layout" }
            SChoice { section: "launcher"; key: "position"; title: "Position"; options: [{ value: "center", label: "Center" }, { value: "top", label: "Top" }]; current: parent.l.position; onPicked: v => parent.l.position = v }
            SSlider { section: "launcher"; key: "width"; title: "Width"; value: parent.l.width; from: 480; to: 960; step: 10; suffix: "px"; onMoved: v => parent.l.width = v }
            SSlider { section: "launcher"; key: "maxResults"; title: "Visible results"; value: parent.l.maxResults; from: 4; to: 14; step: 1; onMoved: v => parent.l.maxResults = v }
            SSlider { section: "launcher"; key: "iconSize"; title: "Icon size"; value: parent.l.iconSize; from: 16; to: 40; step: 1; suffix: "px"; onMoved: v => parent.l.iconSize = v }
            SToggle { section: "launcher"; key: "showCategories"; title: "Category bar"; checked: parent.l.showCategories; onToggled: v => parent.l.showCategories = v }
            Heading { no: "B"; text: "Search" }
            SChoice { section: "launcher"; key: "sort"; title: "Empty query order"; options: [{ value: "frecency", label: "Most used" }, { value: "alpha", label: "A–Z" }]; current: parent.l.sort; onPicked: v => parent.l.sort = v }
            SToggle { section: "launcher"; key: "fileSearch"; title: "File search ( / )"; desc: "Searches your home folder with find, six levels deep, hidden folders skipped."; checked: parent.l.fileSearch; onToggled: v => parent.l.fileSearch = v }
            SToggle { section: "launcher"; key: "calculator"; title: "Calculator ( = )"; checked: parent.l.calculator; onToggled: v => parent.l.calculator = v }
            SToggle { section: "launcher"; key: "windows"; title: "Open windows"; desc: "Matching windows come first; Enter jumps to them."; checked: parent.l.windows; onToggled: v => parent.l.windows = v }
            SToggle { section: "launcher"; key: "convert"; title: "Conversions"; desc: "Type “10 km to mi” or “100 usd to eur”. Currency uses the ECB's daily rates."; checked: parent.l.convert; onToggled: v => parent.l.convert = v }
            SToggle { section: "launcher"; key: "emoji"; title: "Emoji ( : )"; desc: "Enter copies the emoji."; checked: parent.l.emoji; onToggled: v => parent.l.emoji = v }
            SToggle { section: "launcher"; key: "webSearch"; title: "Web search ( ? )"; desc: "Also offered when nothing else matches."; checked: parent.l.webSearch; onToggled: v => parent.l.webSearch = v }
            SText { visible: parent.l.webSearch; section: "launcher"; key: "searchEngine"; title: "Search engine"; desc: "Address with %s where the search goes."; value: parent.l.searchEngine; onCommitted: v => parent.l.searchEngine = v }
            SSlider { section: "launcher"; key: "historySize"; title: "Command history"; value: parent.l.historySize; from: 0; to: 100; step: 5; onMoved: v => parent.l.historySize = v }
            SText { section: "general"; key: "terminal"; title: "Terminal"; desc: "For terminal apps. Empty picks one automatically (now: " + Session.terminal + ")."; placeholder: "auto"; value: win.g.terminal; onCommitted: v => win.g.terminal = v }
        }
    }

    // ---------------------------------------------------------------- Notifications
    Component {
        id: notifications
        ColumnLayout {
            spacing: 0
            readonly property var n: Config.notifications
            Heading { no: "A"; text: "Popups" }
            SChoice {
                section: "notifications"; key: "position"
                title: "Position"
                options: [{ value: "top-left", label: "↖" }, { value: "top-center", label: "↑" }, { value: "top-right", label: "↗" }, { value: "bottom-left", label: "↙" }, { value: "bottom-right", label: "↘" }]
                current: parent.n.position
                onPicked: v => parent.n.position = v
            }
            SSlider { section: "notifications"; key: "timeout"; title: "Duration"; desc: "Apps can ask for their own."; value: parent.n.timeout / 1000; from: 2; to: 20; step: 1; suffix: "s"; onMoved: v => parent.n.timeout = v * 1000 }
            SSlider { section: "notifications"; key: "criticalTimeout"; title: "Critical duration"; desc: "0 keeps critical ones until dismissed."; value: parent.n.criticalTimeout / 1000; from: 0; to: 60; step: 1; suffix: "s"; onMoved: v => parent.n.criticalTimeout = v * 1000 }
            SSlider { section: "notifications"; key: "maxPopups"; title: "Max on screen"; value: parent.n.maxPopups; from: 1; to: 8; step: 1; onMoved: v => parent.n.maxPopups = v }
            SSlider { section: "notifications"; key: "width"; title: "Width"; value: parent.n.width; from: 300; to: 520; step: 10; suffix: "px"; onMoved: v => parent.n.width = v }
            Heading { no: "B"; text: "Behaviour" }
            SToggle { section: "notifications"; key: "dnd"; title: "Do not disturb"; desc: "Only critical notifications pop up; everything still lands in the center."; checked: parent.n.dnd; onToggled: v => parent.n.dnd = v }
            SToggle { section: "notifications"; key: "groupByApp"; title: "Group by app"; checked: parent.n.groupByApp; onToggled: v => parent.n.groupByApp = v }
            SSlider { section: "notifications"; key: "historySize"; title: "History size"; value: parent.n.historySize; from: 10; to: 200; step: 10; onMoved: v => parent.n.historySize = v }
            Heading { no: "C"; text: "Muted apps" }
            T { text: parent.n.mutedApps.length ? "These never pop up (mute/unmute from the bell in the notification center)." : "None. Mute an app from the bell next to its group in the notification center."; color: Theme.mute; size: 12; Layout.bottomMargin: 8; wrapMode: Text.Wrap; Layout.fillWidth: true }
            Repeater {
                model: parent.n.mutedApps
                SRow {
                    required property string modelData
                    title: modelData
                    IconButton { icon: "x"; onClicked: Notifs.setMuted(modelData, false) }
                }
            }
        }
    }

    // ---------------------------------------------------------------- Windows
    Component {
        id: windows
        ColumnLayout {
            spacing: 0
            readonly property var w: Config.windows
            readonly property var sync: Shell.sync
            readonly property bool niri: Compositor.name === "niri"
            readonly property string file: niri ? "fathom.kdl" : "fathom.lua"
            Heading { no: "A"; text: parent.niri ? "Niri integration" : "Compositor" }
            T {
                visible: !parent.niri && !parent.sync
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                wrapMode: Text.Wrap
                color: Theme.mute
                size: 12.5
                text: "On Hyprland, window borders, gaps, corners and blur come from your Hyprland config. Fathom only writes Hyprland's Lua config (0.55+), so with hyprland.conf the settings below don't apply."
            }
            T {
                visible: !parent.niri && !!parent.sync
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                wrapMode: Text.Wrap
                color: Theme.mute
                size: 12.5
                text: "Fathom writes these settings, plus blur behind its panels, to ~/.config/hypr/fathom.lua and reloads Hyprland. Add  require(\"fathom\")  as the last line of hyprland.lua so nothing after it overrides them. Nothing is written until you switch this on."
            }
            T {
                visible: parent.niri
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                wrapMode: Text.Wrap
                color: Theme.mute
                size: 12.5
                text: "Niri draws window borders, focus rings, shadows and corners itself, so Fathom writes these settings to ~/.config/niri/fathom.kdl. Niri applies them live once your config.kdl includes that file (as its last include, so nothing later overrides it). Nothing is written until you switch this on."
            }
            SToggle { visible: !!parent.sync; section: "windows"; key: "manage"; title: parent.niri ? "Manage niri decorations" : "Manage Hyprland decorations"; checked: parent.w.manage; onToggled: v => parent.w.manage = v }
            Component.onCompleted: Shell.sync?.recheck()
            SRow {
                visible: !!parent.sync
                title: !parent.sync?.included ? parent.file + " is not included yet"
                    : parent.sync.overriddenBy.length ? "Overridden by " + parent.sync.overriddenBy.join(", ") : parent.file + " is included"
                desc: !parent.sync?.included ? (parent.niri ? 'Add  include optional=true "fathom.kdl"  as the last include in config.kdl.' : 'Add  require("fathom")  as the last line of hyprland.lua.')
                    : parent.sync.overriddenBy.length ? "Niri lets later includes win, so these colours never reach your windows. Fix moves the include to the end of config.kdl (a backup is saved first)."
                    : parent.sync.lastBackup ? "Moved to the end. Backup: " + parent.sync.lastBackup : "Changes apply to your windows immediately."
                RowLayout {
                    spacing: 6
                    PillButton { visible: (Shell.sync?.overriddenBy.length ?? 0) > 0; solid: true; text: "Fix"; icon: "check"; onClicked: Shell.sync.fixOrder() }
                    IconButton { icon: "refresh-cw"; onClicked: Shell.sync?.recheck() }
                }
            }
            Heading { no: "B"; text: "Focus" }
            SChoice {
                section: "windows"; key: "mode"
                title: "Indicator"
                desc: "Ring sits outside the window; border is drawn inside it."
                options: [{ value: "ring", label: "Ring" }, { value: "border", label: "Border" }, { value: "off", label: "Off" }]
                current: parent.w.mode
                onPicked: v => parent.w.mode = v
            }
            SSlider { section: "windows"; key: "width"; title: "Thickness"; value: parent.w.width; from: 1; to: 8; step: 1; suffix: "px"; onMoved: v => parent.w.width = v }
            SColor { section: "windows"; key: "activeColor"; title: "Active colour"; desc: "Empty follows the accent."; value: parent.w.activeColor; fallback: Theme.accent; onPicked: v => parent.w.activeColor = v }
            SColor { section: "windows"; key: "inactiveColor"; title: "Inactive colour"; value: parent.w.inactiveColor; fallback: "transparent"; presets: ["#00000000", "#55555d", "#141418", "#ffffff22"]; onPicked: v => parent.w.inactiveColor = v }
            SColor { section: "windows"; key: "urgentColor"; title: "Urgent colour"; value: parent.w.urgentColor; fallback: Theme.danger; onPicked: v => parent.w.urgentColor = v }
            Heading { no: "C"; text: "Shape" }
            SSlider { section: "windows"; key: "cornerRadius"; title: "Corner radius"; value: parent.w.cornerRadius; from: 0; to: 24; step: 1; suffix: "px"; onMoved: v => parent.w.cornerRadius = v }
            SSlider { section: "windows"; key: "gaps"; title: "Gaps"; value: parent.w.gaps; from: 0; to: 48; step: 1; suffix: "px"; onMoved: v => parent.w.gaps = v }
            SToggle { section: "windows"; key: "shadow"; title: "Window shadows"; checked: parent.w.shadow; onToggled: v => parent.w.shadow = v }
            SSlider { section: "windows"; key: "shadowOpacity"; visible: parent.w.shadow; title: "Shadow strength"; value: parent.w.shadowOpacity; from: 0.1; to: 0.9; step: 0.05; decimals: 2; onMoved: v => parent.w.shadowOpacity = v }
        }
    }

    // ---------------------------------------------------------------- Shortcuts
    Component {
        id: shortcuts
        ColumnLayout {
            spacing: 0
            Heading { no: "A"; text: "Keybinds" }
            T {
                visible: !Shell.sync
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                wrapMode: Text.Wrap
                color: Theme.mute
                size: 12.5
                text: "On Hyprland, bind these in your Hyprland config to the commands shown: for example fathom launcher, fathom screenshot region, fathom lock. Fathom writes binds only for niri and Hyprland's Lua config (0.55+)."
            }
            T {
                visible: !!Shell.sync && Compositor.name !== "niri"
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                wrapMode: Text.Wrap
                color: Theme.mute
                size: 12.5
                text: "Fathom writes these to ~/.config/hypr/fathom.lua along with the window settings; require(\"fathom\") at the END of hyprland.lua so they override older binds on the same keys. Write keys niri-style (Mod+Shift+C, Mod+Alt+L, Print); Mod becomes SUPER."
            }
            T {
                visible: Compositor.name === "niri"
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                wrapMode: Text.Wrap
                color: Theme.mute
                size: 12.5
                text: "Niri owns global shortcuts. Fathom writes these to ~/.config/niri/fathom-binds.kdl; include it at the END of config.kdl so it overrides older binds on the same keys. Key syntax is niri's: Mod+Shift+C, Super+Alt+L, Print."
            }
            SToggle { visible: !!Shell.sync; section: "keybinds"; key: "enabled"; title: "Write keybinds"; checked: Config.keybinds.enabled; onToggled: v => Config.keybinds.enabled = v }
            SRow {
                readonly property string file: Compositor.name === "niri" ? "fathom-binds.kdl" : "fathom.lua"
                visible: !!Shell.sync
                title: Shell.sync?.bindsIncluded ? file + " is included" : file + " is not included yet"
                desc: Shell.sync?.bindsIncluded ? "" : Compositor.name === "niri" ? 'Add  include optional=true "fathom-binds.kdl"  as the last line of config.kdl.' : 'Add  require("fathom")  as the last line of hyprland.lua.'
                IconButton { icon: "refresh-cw"; onClicked: Shell.sync?.recheck() }
            }
            Heading { no: "B"; text: "Actions" }
            Repeater {
                model: Config.actions
                SText {
                    section: "keybinds"; key: "keys"
                    required property var modelData
                    title: modelData.title
                    desc: "fathom " + modelData.args.join(" ")
                    fieldWidth: 180
                    placeholder: "unbound"
                    value: Config.keys[modelData.id] ?? ""
                    onCommitted: v => {
                        const k = Object.assign({}, Config.keys);
                        k[modelData.id] = v.trim();
                        Config.keybinds.keys = k;
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- General
    Component {
        id: general
        ColumnLayout {
            spacing: 0
            Heading { no: "A"; text: "Clock" }
            SToggle { section: "general"; key: "clock24h"; title: "24-hour clock"; checked: win.g.clock24h; onToggled: v => win.g.clock24h = v }
            SChoice {
                section: "general"; key: "clockStyle"
                title: "Bar clock style"
                options: [{ value: "mono", label: "Mono" }, { value: "sans", label: "Sans" }, { value: "bold", label: "Bold" }, { value: "pixel", label: "Pixel" }]
                current: win.g.clockStyle
                onPicked: v => win.g.clockStyle = v
            }
            SSlider { section: "general"; key: "clockSize"; title: "Bar clock size"; value: win.g.clockSize; from: 9; to: 24; step: 1; suffix: "px"; onMoved: v => win.g.clockSize = v }
            SToggle { section: "general"; key: "showSeconds"; title: "Seconds in the bar"; desc: "Redraws the clock every second."; checked: win.g.showSeconds; onToggled: v => win.g.showSeconds = v }
            SToggle { section: "general"; key: "showDate"; title: "Date in the bar"; checked: win.g.showDate; onToggled: v => win.g.showDate = v }
            SText { section: "general"; key: "dateFormat"; title: "Date format"; desc: "Qt format: ddd d MMM, yyyy-MM-dd, dddd…"; value: win.g.dateFormat; onCommitted: v => win.g.dateFormat = v }
            SChoice { section: "general"; key: "weekStart"; title: "Week starts on"; options: [{ value: 1, label: "Monday" }, { value: 0, label: "Sunday" }]; current: win.g.weekStart; onPicked: v => win.g.weekStart = v }

            Heading { no: "B"; text: "Weather" }
            SText {
                section: "weather"; key: "location"; title: "Location"
                desc: Weather.error || (Weather.ready ? "Now: " + Weather.place + ", " + Weather.deg(Weather.temp) + ". " : "") + "A city, or latitude,longitude. From Open-Meteo; empty turns weather off."
                placeholder: "off"
                value: Config.weather.location
                onCommitted: v => Config.weather.location = v
            }
            SChoice { section: "weather"; key: "units"; title: "Units"; options: [{ value: "c", label: "°C" }, { value: "f", label: "°F" }]; current: Config.weather.units; onPicked: v => Config.weather.units = v }

            Heading { no: "C"; text: "Feedback" }
            SToggle { section: "general"; key: "osd"; title: "Volume / brightness OSD"; checked: win.g.osd; onToggled: v => win.g.osd = v }
            SToggle { section: "clipboard"; key: "enabled"; title: "Clipboard history"; desc: "Text only, in memory (copied passwords never touch disk)."; checked: Config.clipboard.enabled; onToggled: v => Config.clipboard.enabled = v }
            SSlider { section: "clipboard"; key: "size"; visible: Config.clipboard.enabled; title: "Clipboard entries"; value: Config.clipboard.size; from: 10; to: 200; step: 10; onMoved: v => Config.clipboard.size = v }
            SText { section: "general"; key: "nightLightTemp"; visible: Session.nightLightTool !== ""; title: "Night light temperature"; desc: "Kelvin, via " + Session.nightLightTool; value: win.g.nightLightTemp; onCommitted: v => win.g.nightLightTemp = v }

            Heading { no: "D"; text: "Performance" }
            SToggle { section: "general"; key: "lowResource"; title: "Low-resource mode"; desc: "No blur, shadows or animations; slower resource sampling."; checked: win.g.lowResource; onToggled: v => win.g.lowResource = v }
            SSlider { section: "general"; key: "statsInterval"; title: "Resource sampling"; desc: "CPU/RAM refresh, only while visible."; value: win.g.statsInterval / 1000; from: 0.5; to: 10; step: 0.5; decimals: 1; suffix: "s"; onMoved: v => win.g.statsInterval = v * 1000 }
        }
    }

    // ---------------------------------------------------------------- Config
    Component {
        id: configPage
        ColumnLayout {
            id: cfg
            spacing: 0
            property string exportPath: Quickshell.env("HOME") + "/fathom-config.json"
            Heading { no: "A"; text: "File" }
            SRow { title: "Location"; desc: Config.path + " — edit it by hand and the shell reloads it live." }
            SText { title: "Export / import path"; fieldWidth: 320; value: parent.exportPath; onCommitted: v => parent.exportPath = v }
            SRow { title: "Export"; desc: "Copy the current config to that path."; PillButton { text: "Export"; icon: "arrow-up-right"; onClicked: Config.exportTo(cfg.exportPath) } }
            SRow { title: "Import"; desc: "Replace the current config with that file."; PillButton { text: "Import"; icon: "arrow-down"; onClicked: Config.importFrom(cfg.exportPath) } }
            SRow { title: "Reset everything"; desc: "Goes back to the defaults. The current config is kept as config.json.bak."; PillButton { text: "Reset"; danger: true; icon: "rotate-ccw"; onClicked: Config.resetAll() } }
        }
    }
}
