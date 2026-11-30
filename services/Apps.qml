pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    readonly property var all: DesktopEntries.applications.values.filter(a => !a.noDisplay)
        .slice().sort((a, b) => a.name.localeCompare(b.name))

    // Icon name -> file path, resolved once off the UI thread (bin/icon-paths). Loading files
    // directly avoids Qt's icon engine, which indexes the whole theme (~25 MB measured).
    property var iconPaths: ({})
    function iconFor(name) {
        if (!name) return "";
        if (name.startsWith("/")) return iconPaths[name] ? "file://" + name : "";
        if (name.startsWith("file:") || name.startsWith("image:")) return name;
        const p = iconPaths[name];
        return p ? "file://" + p : "";
    }
    Process {
        id: iconResolver
        command: [Quickshell.shellDir + "/bin/icon-paths", ""].concat(root.all.map(a => a.icon).filter(i => i))
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.split("\n")) {
                    const t = l.indexOf("\t");
                    if (t > 0) m[l.slice(0, t)] = l.slice(t + 1);
                }
                root.iconPaths = m;
            }
        }
    }
    // Re-resolve when apps are installed or removed (DesktopEntries reloads on its own).
    onAllChanged: resolveLater.restart()
    Timer { id: resolveLater; interval: 800; onTriggered: iconResolver.running = true }

    // Fuzzy subsequence score: consecutive runs and word starts win, gaps cost.
    // `fuzzy` off = substring only (used for long descriptive fields).
    function score(text, q, fuzzy = true) {
        if (!text) return 0;
        const t = text.toLowerCase();
        const i0 = t.indexOf(q);
        if (i0 === 0) return 1000 - t.length;
        if (i0 > 0) return 700 - i0 - t.length * 0.1 + (/[\s\-_.]/.test(t[i0 - 1]) ? 150 : 0);
        if (!fuzzy) return 0;
        let s = 0, ti = 0, run = 0;
        for (let qi = 0; qi < q.length; qi++) {
            const at = t.indexOf(q[qi], ti);
            if (at < 0) return 0;
            run = at === ti ? run + 1 : 0;
            s += 10 + run * 8 + (at === 0 || /[\s\-_.]/.test(t[at - 1]) ? 20 : 0) - Math.min(8, at - ti);
            ti = at + 1;
        }
        // Scattered letters across a long name aren't a match.
        return s >= q.length * 14 ? s : 0;
    }

    function frecency(id) {
        const u = state.usage[id];
        if (!u) return 0;
        const days = (Date.now() - u.last) / 86400000;
        return u.count * (days < 1 ? 4 : days < 7 ? 2 : days < 30 ? 1 : 0.5);
    }

    function search(query, category) {
        const q = query.trim().toLowerCase();
        let list = category ? all.filter(a => a.categories.indexOf(category) !== -1) : all;
        if (!q) {
            if (Config.launcher.sort === "frecency")
                list = list.slice().sort((a, b) => frecency(b.id) - frecency(a.id) || a.name.localeCompare(b.name));
            return list;
        }
        const out = [];
        for (const a of list) {
            const s = Math.max(score(a.name, q) * 1.5, score(a.genericName, q, false), score(a.keywords.join(" "), q, false) * 0.8,
                score(a.id, q, false) * 0.6, score(a.comment, q, false) * 0.3);
            if (s > 0) out.push({ a, s: s + frecency(a.id) * 6 });
        }
        return out.sort((x, y) => y.s - x.s).map(x => x.a);
    }

    readonly property var categories: {
        const main = ["Development", "Graphics", "Network", "Office", "AudioVideo", "Game", "System", "Utility", "Settings"];
        return main.filter(c => all.some(a => a.categories.indexOf(c) !== -1));
    }
    readonly property var categoryNames: ({ AudioVideo: "Media", Network: "Internet" })

    function recent(n) {
        return Object.keys(state.usage).sort((a, b) => state.usage[b].last - state.usage[a].last)
            .map(id => all.find(a => a.id === id)).filter(a => a).slice(0, n);
    }

    function launch(app) {
        const u = Object.assign({}, state.usage);
        const prev = u[app.id] || { count: 0 };
        u[app.id] = { count: prev.count + 1, last: Date.now() };
        state.usage = u;
        Session.spawn(app.runInTerminal ? [Session.terminal, "-e"].concat(app.command) : app.command, app.workingDirectory);
    }

    function run(cmd) {
        remember(">" + cmd);
        Session.spawn(["sh", "-c", cmd]);
    }
    function remember(q) {
        state.history = [q].concat(Array.from(state.history).filter(h => h !== q)).slice(0, Config.launcher.historySize);
    }
    readonly property var history: state.history

    FileView {
        path: Quickshell.statePath("launcher.json")
        onAdapterUpdated: writeAdapter()
        onLoadFailed: writeAdapter()
        JsonAdapter {
            id: state
            property var usage: ({})
            property list<string> history: []
        }
    }
}
