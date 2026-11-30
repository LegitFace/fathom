import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

// Keyboard-first launcher. Plain text finds apps, open windows (jump to them) and conversions
// ("10 km to mi", "100 usd to eur"); prefixes: ">" run a command, "=" calculate or convert,
// "/" find files, ":" emoji (copies it), "?" search the web. Nothing found offers a web search.
Surface {
    id: root
    readonly property var c: Config.launcher
    implicitWidth: c.width
    implicitHeight: col.implicitHeight + 2

    property string query: ""
    property string category: ""
    property int sel: 0
    property var files: []
    // Rows cascade in only right after opening; while typing, results must be instant.
    property bool fresh: true
    Timer { running: true; interval: 450; onTriggered: root.fresh = false }

    readonly property string mode: query.startsWith(">") ? "run" : (query.startsWith("=") && c.calculator) ? "calc"
        : (query.startsWith("/") && c.fileSearch) ? "files" : (query.startsWith(":") && c.emoji) ? "emoji"
        : (query.startsWith("?") && c.webSearch) ? "web" : "apps"
    readonly property string arg: mode === "apps" ? query : query.slice(1).trim()

    readonly property var results: {
        if (mode === "run") {
            const hist = Apps.history.filter(h => h.startsWith(">")).map(h => h.slice(1)).filter(h => h !== arg && h.indexOf(arg) !== -1);
            return (arg ? [{ kind: "run", title: arg, sub: "Run command" }] : [])
                .concat(hist.map(h => ({ kind: "run", title: h, sub: "History" })));
        }
        if (mode === "calc") {
            const conv = Convert.convert(arg);
            if (conv) return [{ kind: "calc", title: conv.title, copy: conv.copy, sub: conv.sub }];
            const v = calc(arg);
            return v === null ? [] : [{ kind: "calc", title: String(v), sub: "= " + arg + "   ·   Enter copies" }];
        }
        if (mode === "files") return files.map(f => ({ kind: "file", title: f.slice(f.lastIndexOf("/") + 1), sub: f }));
        if (mode === "emoji") return Emoji.search(arg, 60).map(e => ({ kind: "emoji", glyph: e[0], title: e[1], sub: e[2] + "   ·   Enter copies" }));
        if (mode === "web") return arg ? [webRow(arg)] : [];
        const conv = query && c.convert ? Convert.convert(query) : null;
        const head = conv ? [{ kind: "calc", title: conv.title, copy: conv.copy, sub: conv.sub }] : [];
        const apps = Apps.search(query, category).slice(0, 60).map(a => ({ kind: "app", app: a, title: a.name, sub: a.genericName || a.comment }));
        const out = head.concat(query && c.windows ? windowRows(query) : [], apps);
        return out.length || !query || !c.webSearch ? out : [webRow(query)];
    }
    function windowRows(q) {
        q = q.toLowerCase();
        return Object.values(Compositor.windows)
            .filter(w => (w.title ?? "").toLowerCase().indexOf(q) !== -1 || (w.app_id ?? "").toLowerCase().indexOf(q) !== -1)
            .slice(0, 6)
            .map(w => {
                const e = DesktopEntries.heuristicLookup(w.app_id ?? "");
                const ws = Compositor.workspaces.find(s => s.id === w.workspace_id);
                return { kind: "window", win: w, icon: e?.icon ?? w.app_id ?? "", title: w.title || e?.name || w.app_id,
                         sub: "Open window   ·   " + (e?.name ?? w.app_id ?? "") + (ws ? "   ·   workspace " + ws.idx + (Quickshell.screens.length > 1 ? " on " + ws.output : "") : "") };
            });
    }
    readonly property string engine: c.searchEngine || "https://duckduckgo.com/?q=%s"
    function webRow(q) {
        const host = engine.replace(/^https?:\/\/(www\.)?/, "").split("/")[0];
        return { kind: "web", title: q, sub: "Search the web   ·   " + host };
    }
    onResultsChanged: sel = 0

    function calc(expr) {
        // Only digits and operators reach the evaluator.
        if (!expr || !/^[\d\s+\-*/().%^,e]+$/.test(expr)) return null;
        try {
            const v = Function(`"use strict"; return (${expr.replace(/\^/g, "**").replace(/,/g, ".")});`)();
            return typeof v === "number" && isFinite(v) ? Math.round(v * 1e10) / 1e10 : null;
        } catch (e) { return null; }
    }

    function activate(r) {
        if (!r) return;
        if (r.kind === "app") Apps.launch(r.app);
        else if (r.kind === "run") Apps.run(r.title);
        else if (r.kind === "calc") { if (r.copy !== "") Clipboard.copy(r.copy ?? r.title); }
        else if (r.kind === "file") Session.spawn(["xdg-open", r.sub]);
        else if (r.kind === "window") Compositor.focusWindow(r.win.id);
        else if (r.kind === "emoji") Clipboard.copy(r.glyph);
        else if (r.kind === "web") Session.spawn(["xdg-open", engine.replace("%s", encodeURIComponent(r.title))]);
        Shell.close();
    }

    function cycleCategory(d) {
        const all = [""].concat(Apps.categories);
        category = all[(all.indexOf(category) + d + all.length) % all.length];
    }

    // File search runs off the UI thread in `find`, debounced, capped at 40 hits.
    Timer {
        id: debounce
        interval: 180
        onTriggered: if (root.mode === "files" && root.arg.length > 1) { finder.running = false; finder.running = true; }
    }
    onArgChanged: if (mode === "files") { files = []; debounce.restart(); }
    Process {
        id: finder
        command: ["sh", "-c", 'find "$HOME" -maxdepth 6 -name ".*" -prune -o -iname "*$1*" -print 2>/dev/null | head -n 40', "sh", root.arg]
        stdout: StdioCollector { onStreamFinished: root.files = text.split("\n").filter(l => l) }
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        spacing: 0

        Item {
            Layout.fillWidth: true
            implicitHeight: 64
            Icon {
                id: searchIcon
                name: ({ run: "terminal", calc: "plus", files: "folder", emoji: "smile", web: "globe" })[root.mode] ?? "search"
                size: 18
                color: Theme.mute
                anchors.left: parent.left
                anchors.leftMargin: 22
                anchors.verticalCenter: parent.verticalCenter
            }
            TextInput {
                id: input
                anchors.left: searchIcon.right
                anchors.leftMargin: 14
                anchors.right: modeTag.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.fg
                selectionColor: Theme.fg
                selectedTextColor: Theme.bg
                font.family: Theme.sans
                font.pixelSize: Theme.fs(21)
                font.weight: Font.Medium
                font.letterSpacing: -0.5
                focus: true
                Component.onCompleted: forceActiveFocus()
                onTextChanged: root.query = text
                T {
                    anchors.fill: parent
                    text: "Search apps and windows, or > = / : ?"
                    size: 21
                    color: Theme.dim
                    font.letterSpacing: -0.5
                    visible: !input.text
                }
                Keys.onPressed: e => {
                    const n = root.results.length;
                    const ctrl = e.modifiers & Qt.ControlModifier;
                    if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J)) root.sel = Math.min(n - 1, root.sel + 1);
                    else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K)) root.sel = Math.max(0, root.sel - 1);
                    else if (e.key === Qt.Key_PageDown) root.sel = Math.min(n - 1, root.sel + root.c.maxResults);
                    else if (e.key === Qt.Key_PageUp) root.sel = Math.max(0, root.sel - root.c.maxResults);
                    else if (e.key === Qt.Key_Tab) root.cycleCategory(1);
                    else if (e.key === Qt.Key_Backtab) root.cycleCategory(-1);
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.activate(root.results[root.sel]);
                    else return;
                    e.accepted = true;
                }
            }
            Mono {
                id: modeTag
                anchors.right: parent.right
                anchors.rightMargin: 22
                anchors.verticalCenter: parent.verticalCenter
                text: root.mode === "apps" ? String(root.results.length).padStart(3, "0") : root.mode
                color: root.mode === "apps" ? Theme.dim : Theme.accent
            }
        }
        Divider {}

        Flow {
            visible: root.c.showCategories && root.mode === "apps" && !root.query
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.topMargin: 8
            Layout.bottomMargin: 4
            spacing: 2
            Repeater {
                model: [""].concat(Apps.categories)
                MouseArea {
                    required property string modelData
                    readonly property bool on: root.category === modelData
                    width: catLbl.implicitWidth + 14
                    height: 28
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.category = modelData
                    Mono {
                        id: catLbl
                        size: 9.5
                        anchors.centerIn: parent
                        text: parent.modelData === "" ? "All" : (Apps.categoryNames[parent.modelData] ?? parent.modelData)
                        color: parent.on || parent.containsMouse ? Theme.fg : Theme.mute
                    }
                    Rectangle {
                        width: 4; height: 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        color: Theme.accent
                        scale: parent.on ? 1 : 0
                        Behavior on scale { Anim {} }
                    }
                }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.topMargin: 4
            implicitHeight: Math.min(count, root.c.maxResults) * 52
            visible: count > 0
            clip: true
            model: root.results
            currentIndex: root.sel
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: ListRow {
                id: row
                required property var modelData
                required property int index
                width: list.width
                height: 52
                selected: index === root.sel
                lineBelow: index < list.count - 1
                accent: root.mode === "apps" ? Theme.accent : Theme.accent2
                onClicked: root.activate(modelData)
                onContainsMouseChanged: if (containsMouse) root.sel = index
                Rise { index: row.index; auto: root.fresh }

                Mono {
                    id: no
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: String(row.index + 1).padStart(2, "0")
                    color: row.hot ? row.accent : Theme.dim
                    width: 26
                }
                Image {
                    id: ico
                    visible: (row.modelData.kind === "app" || row.modelData.kind === "window") && status === Image.Ready
                    anchors.left: no.right
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.c.iconSize
                    height: root.c.iconSize
                    sourceSize: Qt.size(root.c.iconSize * 2, root.c.iconSize * 2)
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    // Empty when no file was found, so the glyph below shows instead.
                    source: row.modelData.kind === "app" ? Apps.iconFor(row.modelData.app.icon)
                        : row.modelData.kind === "window" ? Apps.iconFor(row.modelData.icon) : ""
                }
                Text {
                    visible: row.modelData.kind === "emoji"
                    anchors.centerIn: ico
                    text: row.modelData.glyph ?? ""
                    font.pixelSize: 22
                }
                Icon {
                    visible: !ico.visible && row.modelData.kind !== "emoji"
                    anchors.centerIn: ico
                    name: ({ app: "box", file: "file", calc: "copy", window: "app-window", web: "globe" })[row.modelData.kind] ?? "terminal"
                    size: 18
                    color: Theme.mute
                }
                Column {
                    anchors.left: ico.right
                    anchors.leftMargin: 14
                    anchors.right: tail.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    T {
                        width: parent.width
                        text: row.modelData.title
                        size: 14.5
                        weight: Font.Medium
                        color: row.hot ? Theme.fg : Theme.alpha(Theme.fg, 0.86)
                    }
                    T {
                        width: parent.width
                        visible: text !== ""
                        text: row.modelData.sub ?? ""
                        size: 11.5
                        color: Theme.mute
                    }
                }
                Mono {
                    id: tail
                    anchors.right: parent.right
                    anchors.rightMargin: 12 + (row.hot ? row.pad : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.selected ? "↵" : ""
                    color: row.accent
                    size: 13
                }
            }
        }

        T {
            visible: list.count === 0
            Layout.fillWidth: true
            Layout.margins: 22
            text: root.mode === "files" && finder.running ? "Searching…" : root.mode === "files" && root.arg.length < 2 ? "Type at least two characters"
                : root.mode === "run" ? "Type a command" : root.mode === "web" ? "Type what to search for" : "Nothing found"
            color: Theme.dim
        }

        Divider { Layout.topMargin: 6 }
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 22
            Layout.rightMargin: 22
            implicitHeight: 34
            Mono { text: "↑↓ Move   ↵ Open   ⇥ Category"; color: Theme.dim; size: 9.5 }
            Item { Layout.fillWidth: true }
            Mono { text: "> run   = calc   / files   : emoji   ? web"; color: Theme.dim; size: 9.5 }
        }
    }
}
