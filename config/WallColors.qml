pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The "Wallpaper" colour preset: colours picked from the current image wallpaper, in the same
// shape as Theme.presets entries. The image is shrunk to 64 px by bin/wall-colors (vips) and
// read here once per wallpaper change. Built-in wallpapers are drawn from the preset, so they
// have nothing to pick from (usable = false).
Singleton {
    id: root

    readonly property string source: Config.wallpaper.source.replace(/^~/, Quickshell.env("HOME"))
    readonly property bool usable: source !== "" && !source.startsWith("builtin:")
    property var preset: null

    onSourceChanged: extract()
    Component.onCompleted: extract()

    function extract() {
        // Checks the source itself: from onSourceChanged, `usable` hasn't updated yet.
        if (!source || source.startsWith("builtin:")) { preset = null; return; }
        proc.command = [Quickshell.shellDir + "/bin/wall-colors", source];
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector { onStreamFinished: root.preset = root.derive(root.pixels(text)) }
    }

    function pixels(ppm) {
        const t = ppm.trim().split(/\s+/);
        if (t[0] !== "P3") return [];
        const max = Number(t[3]), out = [];
        for (let i = 4; i + 2 < t.length; i += 3) out.push([t[i] / max, t[i + 1] / max, t[i + 2] / max]);
        return out;
    }
    function hsl(p) {
        const [r, g, b] = p, mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2, d = mx - mn;
        if (d === 0) return [0, 0, l];
        const s = d / (1 - Math.abs(2 * l - 1));
        const h = mx === r ? ((g - b) / d + 6) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
        return [h / 6, s, l];
    }
    function hex(h, s, l) { return Qt.hsla(((h % 1) + 1) % 1, s, l, 1).toString(); }

    // Hues weighted by how colourful each pixel is (greys and near-black count for nothing).
    // Accent: the strongest hue. Second accent: the strongest hue at least 60° away, else a
    // split-complement. Ground: near-black tinted toward the accent, like the built-in presets.
    function derive(px) {
        if (!px.length) return null;
        const N = 24, w = new Array(N).fill(0), cx = new Array(N).fill(0), cy = new Array(N).fill(0);
        let total = 0;
        for (const p of px) {
            const [h, s, l] = hsl(p);
            const c = s * (1 - Math.abs(2 * l - 1));      // chroma
            if (c < 0.08) continue;
            const b = Math.floor(h * N) % N;
            w[b] += c; cx[b] += Math.cos(h * 2 * Math.PI) * c; cy[b] += Math.sin(h * 2 * Math.PI) * c;
            total += c;
        }
        const name = "Wallpaper";
        if (total < px.length * 0.01)
            return { name, bg: "#050506", accent: "#f3f3f0", accent2: "#8b8b94", lbg: "#f3f3f0", laccent: "#0c0c0f", laccent2: "#5e5e66" };
        const near = i => w[(i + N - 1) % N] * 0.5 + w[i] + w[(i + 1) % N] * 0.5;
        const meanHue = i => {
            let x = 0, y = 0;
            for (const k of [i - 1, i, i + 1]) { const j = (k + N) % N; x += cx[j]; y += cy[j]; }
            return Math.atan2(y, x) / (2 * Math.PI);
        };
        let a = 0;
        for (let i = 1; i < N; i++) if (near(i) > near(a)) a = i;
        let b = -1;
        for (let i = 0; i < N; i++) {
            const dist = Math.min(Math.abs(i - a), N - Math.abs(i - a));
            if (dist >= 4 && near(i) >= near(a) * 0.15 && (b < 0 || near(i) > near(b))) b = i;
        }
        const h1 = meanHue(a), h2 = b >= 0 ? meanHue(b) : h1 + 0.42;
        return {
            name,
            bg: hex(h1, 0.35, 0.03), accent: hex(h1, 0.8, 0.66), accent2: hex(h2, 0.65, 0.72),
            lbg: hex(h1, 0.25, 0.95), laccent: hex(h1, 0.7, 0.42), laccent2: hex(h2, 0.6, 0.36)
        };
    }
}
