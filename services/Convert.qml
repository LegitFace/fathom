pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Unit and currency conversion for the launcher: "10 km to mi", "72 f in c", "100 usd to eur".
// Units are built in. Currency rates are the European Central Bank's daily reference rates
// (frankfurter.app, no key), fetched the first time a currency is asked for and reused for
// 12 hours. convert() returns { title, copy, sub } or null when the text isn't a conversion.
Singleton {
    id: root

    // Each unit: [dimension, factor to that dimension's base unit]. Lowercase aliases.
    readonly property var units: {
        const u = {};
        const add = (dim, f, ...names) => names.forEach(n => u[n] = [dim, f]);
        add("length", 0.001, "mm"); add("length", 0.01, "cm"); add("length", 1, "m", "meter", "meters", "metre", "metres");
        add("length", 1000, "km"); add("length", 0.0254, "in", "inch", "inches"); add("length", 0.3048, "ft", "foot", "feet");
        add("length", 0.9144, "yd", "yard", "yards"); add("length", 1609.344, "mi", "mile", "miles"); add("length", 1852, "nmi");
        add("mass", 1e-6, "mg"); add("mass", 0.001, "g", "gram", "grams"); add("mass", 1, "kg"); add("mass", 1000, "t", "tonne", "tonnes");
        add("mass", 0.028349523125, "oz", "ounce", "ounces"); add("mass", 0.45359237, "lb", "lbs", "pound", "pounds"); add("mass", 6.35029318, "st", "stone");
        add("volume", 0.001, "ml"); add("volume", 0.01, "cl"); add("volume", 0.1, "dl"); add("volume", 1, "l", "liter", "liters", "litre", "litres");
        add("volume", 1000, "m3"); add("volume", 0.00492892159375, "tsp"); add("volume", 0.01478676478125, "tbsp"); add("volume", 0.0295735295625, "floz");
        add("volume", 0.2365882365, "cup", "cups"); add("volume", 0.473176473, "pt", "pint", "pints"); add("volume", 0.946352946, "qt");
        add("volume", 3.785411784, "gal", "gallon", "gallons");
        add("area", 1e-4, "cm2"); add("area", 1, "m2"); add("area", 1e6, "km2"); add("area", 1e4, "ha"); add("area", 4046.8564224, "acre", "acres");
        add("area", 0.09290304, "ft2", "sqft"); add("area", 2589988.110336, "mi2");
        add("speed", 1, "m/s", "mps"); add("speed", 1 / 3.6, "km/h", "kmh", "kph"); add("speed", 0.44704, "mph"); add("speed", 0.514444, "kn", "knots");
        add("time", 0.001, "ms"); add("time", 1, "s", "sec", "secs", "second", "seconds"); add("time", 60, "min", "mins", "minute", "minutes");
        add("time", 3600, "h", "hr", "hrs", "hour", "hours"); add("time", 86400, "d", "day", "days"); add("time", 604800, "wk", "week", "weeks");
        add("time", 31557600, "yr", "year", "years");
        add("data", 1, "b", "byte", "bytes"); add("data", 1e3, "kb"); add("data", 1e6, "mb"); add("data", 1e9, "gb"); add("data", 1e12, "tb");
        add("data", 1024, "kib"); add("data", 1048576, "mib"); add("data", 1073741824, "gib"); add("data", 1099511627776, "tib");
        for (const t of ["c", "°c", "celsius", "f", "°f", "fahrenheit", "k", "kelvin"]) u[t] = ["temp", 0];
        return u;
    }
    readonly property var symbols: ({ "$": "USD", "€": "EUR", "£": "GBP", "¥": "JPY" })

    property var rates: ({})
    property double fetched: 0
    property bool fetching: false

    function fmt(v) {
        if (Math.abs(v) >= 1e15 || (v !== 0 && Math.abs(v) < 1e-6)) return v.toExponential(4);
        return String(Number(v.toPrecision(7)));
    }
    function toKelvin(v, u) { return u[u.length - 1] === "c" || u === "celsius" ? v + 273.15 : u[u.length - 1] === "f" || u === "fahrenheit" ? (v - 32) * 5 / 9 + 273.15 : v; }
    function fromKelvin(v, u) { return u[u.length - 1] === "c" || u === "celsius" ? v - 273.15 : u[u.length - 1] === "f" || u === "fahrenheit" ? (v - 273.15) * 9 / 5 + 32 : v; }
    function currency(s) {
        const c = symbols[s] ?? s.toUpperCase();
        return /^[A-Z]{3}$/.test(c) ? c : "";
    }

    function convert(text) {
        // "<number> <unit> to|in|as|= <unit>"; the number may also be glued to a symbol: "$20 to eur".
        const m = text.trim().match(/^([$€£¥])?\s*(-?\d[\d.,]*)\s*([^\s\d]\S*)?\s+(?:to|in|as|=)\s+([^\s\d]\S*)$/i);
        if (!m) return null;
        const amount = Number(m[2].replace(/,(?=\d{3}\b)/g, "").replace(",", "."));
        if (!isFinite(amount)) return null;
        const fromRaw = (m[1] || m[3] || "").toLowerCase(), toRaw = m[4].toLowerCase();
        const a = units[fromRaw], b = units[toRaw];
        if (a && b) {
            if (a[0] !== b[0]) return null;
            const v = a[0] === "temp" ? fromKelvin(toKelvin(amount, fromRaw), toRaw) : amount * a[1] / b[1];
            const show = u => a[0] === "temp" ? (u.endsWith("c") || u === "celsius" ? "°C" : u.endsWith("f") || u === "fahrenheit" ? "°F" : "K") : u;
            return { title: fmt(v) + " " + show(toRaw), copy: fmt(v), sub: m[2] + " " + show(fromRaw) + " = " + fmt(v) + " " + show(toRaw) + "   ·   Enter copies" };
        }
        const cf = currency(m[1] || m[3] || ""), ct = currency(m[4]);
        if (!cf || !ct) return null;
        if (Date.now() - fetched > 12 * 3600 * 1000) fetchRates();
        const rf = cf === "EUR" ? 1 : rates[cf], rt = ct === "EUR" ? 1 : rates[ct];
        if (rf === undefined || rt === undefined)
            return fetching || !fetched ? { title: "Fetching exchange rates…", copy: "", sub: cf + " → " + ct } : null;
        const v = amount * rt / rf;
        return { title: v.toFixed(2) + " " + ct, copy: v.toFixed(2), sub: amount + " " + cf + " = " + v.toFixed(4) + " " + ct + "   ·   ECB rate   ·   Enter copies" };
    }

    function fetchRates() {
        if (fetching) return;
        fetching = true;
        proc.running = true;
    }
    // A failed fetch (offline) is tried again a minute later, not after the usual 12 hours.
    function fetchDone(ok) {
        fetched = Date.now() - (ok ? 0 : 12 * 3600 * 1000 - 60000);
        fetching = false;
    }
    Process {
        id: proc
        command: ["curl", "-sfL", "--max-time", "8", "https://api.frankfurter.app/latest?from=EUR"]
        stdout: StdioCollector {
            onStreamFinished: {
                let ok = false;
                try { root.rates = JSON.parse(text).rates; ok = true; } catch (e) {}
                root.fetchDone(ok);
            }
        }
        onExited: code => { if (code !== 0) root.fetchDone(false); }
    }
}
