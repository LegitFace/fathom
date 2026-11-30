pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The launcher's ":" emoji picker. assets/emoji.json (dev/emoji.sh) is read the first time
// it's needed: [[emoji, name, group], …], about 1900 entries without skin-tone variants.
Singleton {
    id: root

    property var list: []
    function ensure() { if (!data.path) data.path = Quickshell.shellDir + "/assets/emoji.json"; }

    FileView {
        id: data
        onLoaded: { try { root.list = JSON.parse(text()); } catch (e) { console.warn("emoji: bad assets/emoji.json"); } }
    }

    // Exact names first, then names starting with the query, then words starting with it, then
    // anywhere; group names ("flags", "food") also match.
    function search(q, limit) {
        ensure();
        q = q.trim().toLowerCase();
        if (!q) return list.slice(0, limit);
        const out = [[], [], [], []];
        for (const e of list) {
            const n = e[1].toLowerCase();
            if (n === q) out[0].push(e);
            else if (n.startsWith(q)) out[1].push(e);
            else if (n.indexOf(" " + q) !== -1 || n.indexOf(":" + q) !== -1) out[2].push(e);
            else if (n.indexOf(q) !== -1 || e[2].toLowerCase().indexOf(q) !== -1) out[3].push(e);
        }
        // Within each tier, shorter names are the more likely meaning ("fire" before "firefighter").
        return [].concat(...out.map(t => t.sort((a, b) => a[1].length - b[1].length))).slice(0, limit);
    }
}
