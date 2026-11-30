pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Current weather and a short forecast from Open-Meteo (free, no account or key).
// The location is whatever is typed in Settings → General → Weather, looked up once with
// Open-Meteo's geocoder; nothing is detected automatically. Empty location = no requests at all.
// Refreshes every 30 minutes while something shows it (ref()/unref()).
Singleton {
    id: root

    readonly property string location: Config.weather.location.trim()
    readonly property bool fahrenheit: Config.weather.units === "f"

    property int users: 0
    function ref() { users++; }
    function unref() { users = Math.max(0, users - 1); }

    property bool ready: false
    property string error: ""
    property string place: ""
    property real lat: NaN
    property real lon: NaN
    property real temp: 0
    property real feels: 0
    property int code: -1
    property bool day: true
    property var daily: []          // [{ date: Date, code, max, min }], today first
    property double fetched: 0      // ms timestamp of the last good update

    readonly property string icon: iconFor(code, day)
    readonly property string condition: textFor(code)

    function deg(v) { return Math.round(v) + "°"; }

    // WMO weather codes, as Open-Meteo reports them.
    function iconFor(c, d) {
        if (c <= 1) return d ? "sun" : "moon";
        if (c === 2) return d ? "cloud-sun" : "cloud-moon";
        if (c === 3) return "cloudy";
        if (c === 45 || c === 48) return "cloud-fog";
        if (c >= 51 && c <= 57) return "cloud-drizzle";
        if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82)) return "cloud-rain";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "cloud-snow";
        if (c >= 95) return "cloud-lightning";
        return "cloud";
    }
    function textFor(c) {
        return ({
            0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Overcast", 45: "Fog", 48: "Freezing fog",
            51: "Light drizzle", 53: "Drizzle", 55: "Heavy drizzle", 56: "Freezing drizzle", 57: "Freezing drizzle",
            61: "Light rain", 63: "Rain", 65: "Heavy rain", 66: "Freezing rain", 67: "Freezing rain",
            71: "Light snow", 73: "Snow", 75: "Heavy snow", 77: "Snow grains",
            80: "Showers", 81: "Showers", 82: "Heavy showers", 85: "Snow showers", 86: "Heavy snow showers",
            95: "Thunderstorm", 96: "Thunderstorm, hail", 99: "Thunderstorm, hail"
        })[c] ?? "";
    }

    // A new location or unit invalidates everything; typing is debounced.
    onLocationChanged: { ready = false; error = ""; place = ""; lat = NaN; lon = NaN; fetched = 0; soon.restart(); }
    onFahrenheitChanged: { fetched = 0; soon.restart(); }
    onUsersChanged: if (users > 0 && Date.now() - fetched > 10 * 60 * 1000) soon.restart()
    Timer { id: soon; interval: 400; onTriggered: root.fetch() }
    Timer {
        running: root.users > 0 && root.location !== ""
        interval: 30 * 60 * 1000
        repeat: true
        onTriggered: root.fetch()
    }

    function fetch() {
        if (!location || users === 0) return;
        const m = location.match(/^(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)$/);
        if (m) {
            lat = Number(m[1]); lon = Number(m[2]); place = location;
        }
        if (isNaN(lat)) {
            // "Zagreb, Croatia" → the geocoder wants just the name.
            geo.query = location;
            geo.command = ["curl", "-sfL", "--max-time", "10",
                "https://geocoding-api.open-meteo.com/v1/search?count=1&format=json&name=" + encodeURIComponent(location.split(",")[0].trim())];
            geo.running = true;
        } else {
            getForecast();
        }
    }
    function getForecast() {
        forecast.command = ["curl", "-sfL", "--max-time", "10",
            `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}`
            + "&current=temperature_2m,apparent_temperature,weather_code,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=4"
            + (fahrenheit ? "&temperature_unit=fahrenheit" : "")];
        forecast.running = true;
    }

    Process {
        id: geo
        property string query
        stdout: StdioCollector {
            onStreamFinished: {
                // Answered after the location was edited again: it's for the old text, and the
                // lookup for the new one is already on its way (onLocationChanged).
                if (geo.query !== root.location) return;
                try {
                    const r = JSON.parse(text).results?.[0];
                    if (!r) { root.error = "Couldn't find “" + root.location + "”"; return; }
                    root.lat = r.latitude; root.lon = r.longitude;
                    root.place = r.name;
                    root.getForecast();
                } catch (e) {
                    root.error = "Weather unavailable (offline?)";
                }
            }
        }
    }
    Process {
        id: forecast
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text), c = j.current, d = j.daily;
                    root.temp = c.temperature_2m;
                    root.feels = c.apparent_temperature;
                    root.code = c.weather_code;
                    root.day = c.is_day === 1;
                    root.daily = d.time.map((t, i) => ({
                        date: new Date(t + "T12:00:00"), code: d.weather_code[i],
                        max: d.temperature_2m_max[i], min: d.temperature_2m_min[i]
                    }));
                    root.error = "";
                    root.ready = true;
                    root.fetched = Date.now();
                } catch (e) {
                    // Keep showing the last good reading; just note the failure.
                    root.error = "Weather unavailable (offline?)";
                }
            }
        }
    }
}
