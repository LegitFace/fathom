//@ pragma UseQApplication
//@ pragma Env QSG_RHI_BACKEND=vulkan
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules.lock

// The lock process: started by Session.lock() in the main shell, holds the session lock,
// checks the password, and exits once unlocked.
// Why separate, and why the basic render loop: with the threaded loop, destroying the session-lock
// surfaces on unlock deadlocks Quickshell's main thread (seen with Quickshell 0.3.2 on niri: the
// process freezes and stops handling input). Keeping the lock out of the main shell, on the basic
// loop, avoids that; if it ever froze anyway, only this short-lived process would.
ShellRoot {
    FontLoader { source: Qt.resolvedUrl("assets/fonts/InterTight.ttf") }
    FontLoader { source: Qt.resolvedUrl("assets/fonts/Silkscreen-Regular.ttf") }
    FontLoader { source: Qt.resolvedUrl("assets/fonts/lucide.ttf") }

    Lock { real: true }
    Component.onCompleted: Session.locked = true

    Connections {
        target: Session
        function onLockedChanged() { if (!Session.locked) quit.start(); }
    }
    // Let the compositor finish unlocking, then end the process (Qt.quit() does nothing under Quickshell).
    Timer { id: quit; interval: 600; onTriggered: Quickshell.execDetached(["kill", String(Quickshell.processId)]) }
}
