//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QSG_RHI_BACKEND=vulkan
//@ pragma Env QSG_RENDER_LOOP=threaded
// Vulkan is the main memory saving (anonymous 140 -> 76 MB here with the old GL backend as the
// baseline). The threaded loop syncs animations to each display's refresh (the basic loop
// ticks them on a ~60 Hz timer, which looks choppy on high-refresh screens); with jemalloc
// it costs only ~2 MB per window.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.modules.bar
import qs.modules.overlay
import qs.modules.notifications
import qs.modules.osd
import qs.modules.lock
import qs.modules.settings
import qs.modules.wallpaper
import qs.modules.desktop
import qs.modules.capture
import qs.modules.polkit

ShellRoot {
    id: root

    FontLoader { source: Qt.resolvedUrl("assets/fonts/InterTight.ttf") }
    FontLoader { source: Qt.resolvedUrl("assets/fonts/Silkscreen-Regular.ttf") }
    FontLoader { source: Qt.resolvedUrl("assets/fonts/lucide.ttf") }

    readonly property var screens: Quickshell.screens.filter(s => !Config.onlyOutput || s.name === Config.onlyOutput)

    Variants {
        model: Config.wallpaper.enabled ? root.screens : []
        Wallpaper {}
    }

    Variants {
        model: Config.visualizer.onDesktop && Spectrum.available && Spectrum.playing ? root.screens : []
        DesktopVisualizer {}
    }

    Variants {
        model: root.screens.filter(s => Config.barFor(s.name).enabled)
        Bar {}
    }
    // Popup hosts and toasts only exist while they're showing: a hidden window would keep
    // its full-size buffers (~45 MB for a 1440p overlay).
    Variants {
        model: root.screens
        Scope {
            id: host
            required property ShellScreen modelData
            readonly property bool open: Shell.panel !== "" && Shell.screen === modelData.name
            onOpenChanged: if (!open) linger.restart()
            Timer { id: linger; interval: Theme.fast + 80 }
            LazyLoader {
                active: host.open || linger.running
                Overlay { modelData: host.modelData }
            }
        }
    }

    LazyLoader {
        active: Notifs.popups.length > 0 || toastLinger.running
        NotificationPopups {}
    }
    Timer { id: toastLinger; interval: Theme.med + 100 }
    Connections {
        target: Notifs
        function onPopupsChanged() { if (Notifs.popups.length === 0) toastLinger.restart(); }
    }
    Osd {}
    Variants {
        model: Capture.selectorAlive ? root.screens : []
        Selector {}
    }
    Countdown {}
    Preview {}
    Lock {}
    Polkit {}
    LazyLoader {
        active: Shell.settingsOpen
        SettingsWindow {}
    }
    NiriSync {}
    HyprSync {}

    Component.onCompleted: {
        if (Config.general.lockOnStartup && !Config.tryMode) Session.lock();
        Apps.all;   // load apps and resolve their icons in the background, so the launcher opens complete
        AppThemes.start();
    }

    // Bind these in the compositor, e.g. niri: `Mod+Space { spawn "fathom" "launcher"; }`.
    IpcHandler {
        target: "launcher"
        function toggle(): void { Shell.toggle("launcher"); }
        function clipboard(): void { Shell.toggle("clipboard"); }
        // Debug: what the launcher would list for a query.
        function search(q: string): string { return Apps.search(q, "").slice(0, 5).map(a => a.name).join(" | "); }
    }
    IpcHandler {
        target: "panel"
        function toggle(name: string): void { Shell.toggle(name); }
        function close(): void { Shell.close(); }
    }
    IpcHandler {
        target: "session"
        function lock(): void { Session.lock(); }
        function menu(): void { Shell.toggle("power"); }
        function lockPreview(): void { Session.lockPreview = true; }
    }
    IpcHandler {
        target: "settings"
        function open(): void { Shell.openSettings(""); }
        function toggle(): void { Shell.settingsOpen = !Shell.settingsOpen; }
        function page(name: string): void { Shell.openSettings(name); }
    }
    // Dev only (FATHOM_DEV=1): drive the module editor without a pointer.
    IpcHandler {
        target: "dev"
        enabled: Quickshell.env("FATHOM_DEV") !== ""
        function scroll(y: int): void { Shell.dev.flick.contentY = y; }
        // Lift `mod` from `from`, hover zone `to` at slot `slot`; drop unless hold is set.
        function drag(mod: string, from: string, to: string, slot: int, hold: bool): string {
            const ed = Shell.dev.editor;
            const z = to === "pool" ? ed.poolZone : ed.zones[["left", "center", "right"].indexOf(to)];
            ed.dragMod = mod; ed.from = from; ed.grab = Qt.point(10, 10);
            const p = z.mapToItem(ed, 20, to === "pool" ? 20 : z.listTop + slot * (ed.chipH + ed.gap) + ed.chipH / 2);
            ed.move(p);
            const where = ed.over + ":" + ed.overIdx;
            if (!hold) ed.drop();
            return where + " -> " + JSON.stringify({ left: Array.from(Config.bar.left), center: Array.from(Config.bar.center), right: Array.from(Config.bar.right) });
        }
    }
    IpcHandler {
        target: "notifications"
        function toggleDnd(): void { Notifs.toggleDnd(); }
        function clear(): void { Notifs.clearAll(); }
        function center(): void { Shell.toggle("notifications"); }
    }
    IpcHandler {
        target: "audio"
        function up(): void { Audio.setVolume(Audio.volume + 0.05); }
        function down(): void { Audio.setVolume(Audio.volume - 0.05); }
        function mute(): void { Audio.toggleMute(); }
        function micMute(): void { Audio.toggleMicMute(); }
    }
    IpcHandler {
        target: "brightness"
        function up(): void { Brightness.set(Brightness.value + 0.05); }
        function down(): void { Brightness.set(Brightness.value - 0.05); }
    }
    IpcHandler {
        target: "screenshot"
        function region(): void { Capture.take("region"); }
        function screen(): void { Capture.take("screen"); }
        function window(): void { Capture.take("window"); }
        function panel(): void { Shell.toggle("capture"); }
    }
}
