pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Text clipboard history. wl-paste --watch runs a tiny command per copy and we
// read one base64 line per entry from its stdout: no polling, no extra daemon.
// shortcut: text only and kept in memory (not on disk, so copied passwords don't
// persist); add image support / opt-in persistence if wanted.
Singleton {
    id: root

    property list<string> entries: []
    readonly property bool enabled: Config.clipboard.enabled

    function copy(text) {
        copier.command = ["wl-copy", "--", text];
        copier.running = true;
    }
    function remove(text) { entries = entries.filter(e => e !== text); }
    function clear() { entries = []; }

    Process {
        id: watcher
        running: root.enabled
        command: ["wl-paste", "--type", "text", "--watch", "sh", "-c", "base64 -w0; echo"]
        stdout: SplitParser {
            onRead: line => {
                if (!line) return;
                let t;
                try { t = Qt.atob(line); } catch (e) { return; }
                // Base64 decodes to Latin-1 bytes; re-decode as UTF-8.
                try { t = decodeURIComponent(escape(t)); } catch (e) {}
                // MAX_ARG_STRLEN: wl-copy gets the text as an argument.
                if (!t.trim() || t.length > 100000) return;
                root.entries = [t].concat(root.entries.filter(e => e !== t)).slice(0, Config.clipboard.size);
            }
        }
        // wl-paste exits if the compositor restarts; keep it alive.
        onExited: if (root.enabled) restart.start()
    }
    Timer { id: restart; interval: 2000; onTriggered: watcher.running = true }

    Process { id: copier }
}
