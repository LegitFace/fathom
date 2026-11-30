import QtQuick
import Quickshell.Io

// Every setting and its default. Config holds one bound to the file; another, untouched, is the defaults.
JsonAdapter {

    property JsonObject appearance: JsonObject {
        property string palette: "signal"     // a Theme.presets key, or "wallpaper" (colours from the image)
        property string mode: "dark"          // dark | light | auto
        property int lightFrom: 7             // auto mode: light between these hours
        property int darkFrom: 19
        property string accent: ""            // hex overrides; empty = palette value
        property string accent2: ""
        property string background: ""
        property string foreground: ""
        property string fontSans: "Inter Tight"
        property string fontMono: "JetBrains Mono"
        property string fontPixel: "Silkscreen"
        property real fontScale: 1.0
        property int radius: 14
        property real panelOpacity: 0.88
        property real barOpacity: 0.72
        property real panelGlow: 0.7        // accent light inside panels, 0 = off
        property bool blur: true
        property bool blurWindows: true     // blur shows the windows behind panels; false = only the wallpaper (cheaper)
        property bool shadows: true
        property bool borders: true
        property real animationSpeed: 1.0
        property bool reducedMotion: false
    }

    property JsonObject wallpaper: JsonObject {
        property bool enabled: true
        property string source: "builtin:glow"  // builtin:<glow|gradient|contour|grid|plain> or an image path
        property var monitors: ({})             // output name -> source, overriding `source`
        property string fill: "crop"            // crop | fit
        property real dim: 0                    // darken images 0..1
        property real grain: 1                  // built-ins: film grain, 0..1
        property string folder: "~/Pictures/Wallpapers"
    }

    // Fathom's colours in other apps (bin/app-themes). Off restores each app's original config.
    property JsonObject apps: JsonObject {
        property bool gtk: false                // GTK 3/4 + libadwaita apps, dark/light preference
        property bool ghostty: false            // terminal colours, reloaded live
        property bool zen: false                // Zen browser accent (next start)
        property bool discord: false            // Fathom + Fathom AMOLED themes for Vencord / Vesktop
        property bool qt: false                 // qt5ct / qt6ct colour scheme
        property bool kitty: false
        property bool alacritty: false
        property bool foot: false
        property bool wezterm: false            // adds a "Fathom" colour scheme to pick
        property bool btop: false
        property bool fuzzel: false
        property bool neovim: false             // adds :colorscheme fathom
        property bool helix: false
        property bool zed: false                // adds a "Fathom" theme to pick
    }

    property JsonObject weather: JsonObject {
        property string location: ""            // city name or "lat,lon"; empty = off (no requests)
        property string units: "c"              // c | f
    }

    property JsonObject capture: JsonObject {
        property string folder: "~/Pictures/Screenshots"
        property string name: "'Fathom' yyyy-MM-dd HH-mm-ss" // Qt date format; quote literal text
        property bool copy: true                // also put the image on the clipboard
        property bool preview: true             // thumbnail card with actions after each shot
        property bool pointer: false            // include the cursor (screen / window)
        property bool loupe: true               // magnifier while selecting a region
        property int delay: 0                   // seconds
    }

    property JsonObject lock: JsonObject {
        property string layout: "corner"        // corner | center
        property string clockStyle: "bold"      // bold | light | pixel | split
        property real clockScale: 1
        property string background: "theme"     // theme | wallpaper
        property real blur: 0.6                 // wallpaper background: 0..1
        property real dim: 0.45                 // wallpaper background: 0..1
        property bool grid: true
        property bool glow: true
        property bool date: true
        property string greeting: ""
        property bool media: true
        property bool idleHint: true
    }

    property JsonObject visualizer: JsonObject {
        property string style: "wave"           // bars | mirror | line | wave | waveform | blocks
        property string barStyle: "bars"        // style for the small one in the bar
        property string source: "player"        // player (its own stream: calls don't move it) | all
        property bool inBar: true               // media module in the bar
        property bool inPanel: true             // media popup
        property bool onDesktop: false          // strip along the bottom of the desktop
        property bool onLock: true              // lock screen
        property int fps: 40
        property int bands: 40
        property bool onlyWhilePlaying: true
    }

    property JsonObject graphs: JsonObject {
        property bool inBar: false              // CPU / memory sparklines in the bar's resources module
        property int history: 60                // samples kept
    }

    property JsonObject bar: JsonObject {
        property string position: "top"       // top | bottom
        property int height: 40
        property bool floating: false
        property int margin: 10               // gap to screen edge when floating
        property int padding: 14
        property int spacing: 6
        property bool showLogo: true
        property bool trayCollapsed: false    // tray icons folded behind the arrow (attention ones stay)
        property list<string> left: ["launcher", "workspaces", "window"]
        property list<string> center: ["clock"]
        property list<string> right: ["media", "tray", "resources", "network", "audio", "mic", "battery", "notifications", "quicksettings", "power"]
        property var monitors: ({})           // output name -> { enabled, position, left, center, right }
    }

    property JsonObject workspaces: JsonObject {
        property string style: "numbers"      // numbers | dots | names
        property bool allOutputs: false       // show every output's workspaces on each bar
        property var labels: ({})             // idx -> label
    }

    property JsonObject launcher: JsonObject {
        property int width: 640
        property int maxResults: 8
        property int iconSize: 28
        property string position: "center"    // center | top
        property string sort: "frecency"      // frecency | alpha
        property bool showCategories: true
        property bool fileSearch: true        // "/" prefix
        property bool calculator: true        // "=" prefix
        property bool emoji: true             // ":" prefix, copies the emoji
        property bool webSearch: true         // "?" prefix, and the fallback when nothing matches
        property string searchEngine: "https://duckduckgo.com/?q=%s"   // %s = the query
        property bool windows: true           // open windows in results (Enter focuses them)
        property bool convert: true           // "10 km to mi", "100 usd to eur" in plain search
        property int historySize: 30
    }

    property JsonObject notifications: JsonObject {
        property string position: "top-right" // top-right | top-left | top-center | bottom-right | bottom-left
        property int timeout: 5000
        property int criticalTimeout: 0       // 0 = stay until dismissed
        property int maxPopups: 4
        property bool dnd: false
        property bool groupByApp: true
        property int historySize: 60
        property list<string> mutedApps: []
        property int width: 380
    }

    property JsonObject general: JsonObject {
        property string terminal: ""          // empty = auto-detect
        property bool clock24h: true
        property bool showSeconds: false
        property bool showDate: true
        property string clockStyle: "mono"    // mono | sans | bold | pixel
        property int clockSize: 12
        property string dateFormat: "ddd d MMM"
        property int weekStart: 1             // 0 = Sunday, 1 = Monday
        property bool lockOnStartup: false
        property int idleLockMinutes: 0       // 0 = never
        property bool lockBeforeSuspend: true
        property int statsInterval: 2000
        property bool lowResource: false
        property bool osd: true
        property string nightLightTemp: "4000"
    }

    // Mirrored to ~/.config/niri/fathom.kdl (only when `manage` is on).
    property JsonObject windows: JsonObject {
        property bool manage: false
        property string mode: "ring"          // ring | border | off
        property int width: 2
        property string activeColor: ""       // empty = accent
        property string inactiveColor: "#00000000"
        property string urgentColor: ""       // empty = danger
        property int cornerRadius: 12
        property int gaps: 16
        property bool shadow: true
        property real shadowOpacity: 0.45
    }

    // Written to ~/.config/niri/fathom-binds.kdl when enabled.
    property JsonObject keybinds: JsonObject {
        property bool enabled: false
        property var keys: ({
            launcher: "Mod+Space", clipboard: "Mod+Shift+C", power: "Mod+Escape", lock: "Mod+Alt+L",
            notifications: "Mod+N", quicksettings: "Mod+S", settings: "Mod+Shift+S", dnd: "", system: "", media: "",
            shotRegion: "Print", shotScreen: "Ctrl+Print", shotWindow: "Alt+Print", capture: "Mod+Print"
        })
    }

    property JsonObject clipboard: JsonObject {
        property bool enabled: true
        property int size: 50
    }
}
