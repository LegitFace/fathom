import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.config
import qs.services

// The real lock runs in its own process (lock.qml, started by Session.lock()) on the basic render
// loop: with the threaded loop, unlocking deadlocks Quickshell's main thread, so the main shell
// never holds a session lock. If the lock process dies while locked, the compositor keeps the
// session locked (that's the protocol's point); recover from a TTY with `fathom lock` or another locker.
Scope {
    id: root
    property bool real: false           // true only in the lock process

    property string buffer: ""
    property string status: ""          // "" | checking | wrong | error | ok
    readonly property bool active: Session.locked || Session.lockPreview

    function submit() {
        if (!buffer || pam.active) return;
        status = "checking";
        pam.start();
    }
    // Success: the surfaces fade out first, then the session actually unlocks.
    property bool leaving: false
    function unlocked() {
        status = "ok";
        leaving = true;
        finish.restart();
    }
    Timer {
        id: finish
        interval: Theme.motion ? 420 : 0
        onTriggered: {
            root.buffer = "";
            root.status = "";
            root.leaving = false;
            Session.locked = false;
            Session.lockPreview = false;
        }
    }

    PamContext {
        id: pam
        // pam_unix only: no faillock counters, no fingerprint prompts.
        configDirectory: Quickshell.shellDir + "/assets/pam"
        config: "password.conf"
        onResponseRequiredChanged: {
            if (!responseRequired) return;
            respond(root.buffer);
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.unlocked();
            } else {
                root.buffer = "";
                root.status = result === PamResult.Failed ? "wrong" : "error";
            }
        }
        onError: err => {
            root.buffer = "";
            root.status = "error";
            console.warn("lock: PAM error", PamError.toString(err));
        }
    }

    WlSessionLock {
        locked: root.real && Session.locked
        WlSessionLockSurface {
            color: Theme.bg
            LockSurface { anchors.fill: parent; lock: root }
        }
    }

    // Safe test: same UI and PAM flow on a plain overlay; Escape always gets you out.
    LazyLoader {
        active: Session.lockPreview && !Session.locked
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.bg
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "fathom-lock-preview"
            screen: Quickshell.screens.find(s => s.name === Compositor.focusedOutput) ?? Quickshell.screens[0]
            LockSurface { anchors.fill: parent; lock: root; preview: true }
        }
    }

    IdleMonitor {
        enabled: !root.real && Config.general.idleLockMinutes > 0
        timeout: Config.general.idleLockMinutes * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Session.lock()
    }
}
