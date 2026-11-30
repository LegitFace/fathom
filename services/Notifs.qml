pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config

// org.freedesktop.Notifications server. If another daemon already owns the name
// (another shell, mako, dunst...), Quickshell fails to register and this stays empty
// until that daemon exits; then it takes over by itself.
Singleton {
    id: root

    readonly property var c: Config.notifications
    // Newest first. Each entry wraps a live Notification while it exists.
    property list<QtObject> list: []
    readonly property var popups: list.filter(e => e.popup)
    readonly property int count: list.length
    property bool seen: true      // false once something arrives while the center is closed

    function groups() {
        if (!c.groupByApp) return list.map(e => ({ app: e.app, items: [e] }));
        const g = [];
        const idx = {};
        for (const e of list) {
            if (idx[e.app] === undefined) { idx[e.app] = g.length; g.push({ app: e.app, items: [] }); }
            g[idx[e.app]].items.push(e);
        }
        return g;
    }

    function dismiss(e) {
        e.notification?.dismiss();
        remove(e);
    }
    function remove(e) {
        list = list.filter(x => x !== e);
        e.destroy();
    }
    function clearAll() {
        for (const e of list.slice()) dismiss(e);
    }
    function clearApp(app) {
        for (const e of list.filter(x => x.app === app)) dismiss(e);
    }
    function toggleDnd() { c.dnd = !c.dnd; }
    function isMuted(app) { return c.mutedApps.indexOf(app) !== -1; }
    function setMuted(app, on) {
        const l = Array.from(c.mutedApps).filter(a => a !== app);
        if (on) l.push(app);
        c.mutedApps = l;
    }

    NotificationServer {
        keepOnReload: true
        actionsSupported: true
        actionIconsSupported: false
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            const app = n.appName || "Unknown";
            const critical = n.urgency === NotificationUrgency.Critical;
            const quiet = (root.c.dnd && !critical) || root.isMuted(app);
            const e = entry.createObject(root, { notification: n, app: app, popup: !quiet });
            // Replacement (same id) or overflow: drop old entries.
            const keep = root.list.filter(x => x.id !== n.id).slice(0, root.c.historySize - 1);
            for (const old of root.list) if (keep.indexOf(old) === -1) {
                // Pushed out of the history: close it on the bus too, or the server tracks it for
                // good. (A replaced one, same id, lives on as the new entry.)
                if (old.id !== n.id) old.notification?.expire();
                old.destroy();
            }
            root.list = [e].concat(keep);
            if (!quiet) root.seen = false;
        }
    }

    Component {
        id: entry
        QtObject {
            id: e
            property Notification notification
            property string app
            property bool popup
            // Copied so history survives the Notification being closed by the app.
            property int id: notification?.id ?? 0
            property string summary: notification?.summary ?? ""
            property string body: notification?.body ?? ""
            property string appIcon: notification?.appIcon ?? ""
            property string image: notification?.image ?? ""
            property int urgency: notification?.urgency ?? NotificationUrgency.Normal
            property var actions: notification?.actions ?? []
            property date time: new Date()

            readonly property int timeout: {
                if (urgency === NotificationUrgency.Critical) return root.c.criticalTimeout;
                const t = notification?.expireTimeout ?? -1;
                return t > 0 ? t : root.c.timeout;
            }

            function invoke(action) {
                action.invoke();
                if (!notification?.resident) root.remove(e);
            }

            readonly property Connections conn: Connections {
                target: e.notification
                function onClosed() {
                    // Keep it in history: freeze the copied fields (self-assignment breaks
                    // the bindings), then let go of the live object.
                    e.id = e.id; e.summary = e.summary; e.body = e.body;
                    e.appIcon = e.appIcon; e.image = e.image; e.urgency = e.urgency;
                    e.popup = false;
                    e.notification = null;
                    e.actions = [];
                }
            }
            readonly property Timer timer: Timer {
                running: e.popup && e.timeout > 0
                interval: e.timeout
                onTriggered: e.popup = false
            }
        }
    }
}
