# Fathom

A desktop shell for [niri](https://github.com/YaLTeR/niri) and [Hyprland](https://hypr.land), built on [Quickshell](https://quickshell.org).

Built to stay light (~90 MB PSS, ~0% idle CPU on two monitors) with Vulkan rendering, on-demand popup windows, ten dark/light colour presets, GPU-drawn wallpapers, and live settings.

## Features

- **Bar** — Per-monitor drag-and-drop layout (top/bottom, full-width or floating): launcher, workspaces, focused window, clock, media, foldable system tray, CPU/MEM, network, volume/mic, battery, notifications, quick settings, power, plus optional keyboard layout, clipboard, screenshot, caffeine, and weather modules.
- **Launcher** — Fuzzy app search (frecency + categories), open windows, unit/currency conversions (`10 km to mi`, `100 usd to eur`), `=` calculator, `>` commands, `/` files, `:` emoji, and `?` web search.
- **Panels** — Quick settings (Wi-Fi, Bluetooth, DND, stay awake, night light, dark/light/auto, audio devices & per-app volume, brightness, battery), calendar & Open-Meteo weather, MPRIS media player, live system monitor (per-thread CPU, GPU, disk, network, top processes), network latency/throughput monitor, and in-memory clipboard history.
- **Notifications & Polkit** — Built-in notification daemon (grouped center, per-app mute, DND) and polkit authentication agent.
- **Screenshots** — Frozen-frame region selector with pixel magnifier, screen/window capture, countdown timer, clipboard copy, and preview card.
- **Lock screen & Power** — `ext-session-lock` + PAM (`pam_unix`) with clock styles, blur/theme background, media controls, visualizer, and idle/startup/pre-suspend locking; numbered power menu with confirmation for destructive actions.
- **Wallpapers & Visuals** — Five GPU shader wallpapers or cached image wallpapers (per monitor), plus a `cava` audio visualizer (6 styles) for the bar, media panel, lock screen, and desktop.
- **Theming** — Ten presets plus colours extracted from your wallpaper, dark/light/auto mode, and optional opt-in theming for GTK, Qt (`qt5ct`/`qt6ct`), Ghostty, Kitty, Alacritty, Foot, WezTerm, Zen, Discord (Vencord/Vesktop), btop, Fuzzel, Neovim, Helix, Zed, and Spotify (Spicetify) with clean restore.

## Requirements

Arch Linux package names (other distros have equivalents):

| | Packages |
|---|---|
| **Required** | `quickshell` (0.3+), `niri` (26.04+) or `hyprland`, `qt6-base`, `qt6-declarative`, `qt6-svg`, `wl-clipboard` |
| **Recommended** | `jemalloc` (or `gperftools`) for lower memory, `libvips` for wallpaper scaling/colours, `cava` for the audio visualizer |
| **Optional** | `networkmanager`, `bluez`, `pipewire` + `wireplumber`, `upower`, `curl` (weather/currency), `wlsunset` / `gammastep` / `hyprsunset` (night light) |

Inter Tight, Silkscreen, and Lucide icons are bundled in `assets/fonts` (JetBrains Mono is used for mono labels if installed).

## Try it

Nothing permanent is changed; your existing bar/shell is paused and restored when you quit (**Ctrl+C** or **Power menu → Exit Fathom**):

```sh
git clone https://github.com/LegitFace/fathom ~/.local/share/fathom
~/.local/share/fathom/bin/fathom try            # runs Fathom and restores your bar on exit
~/.local/share/fathom/bin/fathom try --binds    # same, with temporary niri keybinds
```

- Set `FATHOM_OUTPUT=HDMI-A-1` to test on one monitor, or `FATHOM_PAUSE="name1 name2"` to control which bar processes are paused.
- Test the lock screen safely before relying on it: `fathom lock-preview` (or **Settings → Lock → Preview**; Esc exits).

## Install

Run `~/.local/share/fathom/bin/fathom install` to link `~/.local/bin/fathom`, then wire it into your compositor:

### niri

Back up `~/.config/niri/config.kdl`, then add:

1. `spawn-at-startup "fathom" "run"` (and remove your previous bar's startup line).
2. `include optional=true "fathom.kdl"` after other includes, then enable **Settings → Windows → Manage niri decorations**.
3. `include optional=true "fathom-binds.kdl"` as the **last** line, then enable **Settings → Shortcuts → Write keybinds**.
4. Optional: **Settings → Lock → Lock on startup**.

### Hyprland

Hyprland support is newer than niri's. Managed decorations and keybinds require Hyprland's Lua config (0.55+); with classic `hyprland.conf`, bind the `fathom` CLI commands yourself.

1. Autostart `fathom run` (e.g. `hl.on("hyprland.start", function () hl.exec_cmd("fathom run") end)`) and remove your previous bar.
2. Optional (Lua config): add `require("fathom")` as the **last** line of `hyprland.lua`, then enable **Settings → Windows → Manage Hyprland decorations** and/or **Settings → Shortcuts → Write keybinds**.
3. Optional: **Settings → Lock → Lock on startup**.

### Update & Uninstall

Run `fathom update` to pull the latest commits and restart Fathom if it's running.

To uninstall, remove the lines you added to your compositor config and run `fathom uninstall`. It removes `~/.local/bin/fathom` and generated compositor files (`fathom.kdl`, `fathom-binds.kdl`, `fathom.lua`). Settings remain in `~/.config/fathom`.

## Keybinds & CLI

Default binds when managed by Fathom (all rebindable in **Settings → Shortcuts**, or bound manually via the `fathom` CLI — run `fathom` for all commands):

| Key | Command | Action |
|---|---|---|
| `Mod+Space` | `fathom launcher` | Launcher |
| `Mod+Shift+C` | `fathom clipboard` | Clipboard history |
| `Mod+Escape` | `fathom power` | Power menu |
| `Mod+Alt+L` | `fathom lock` | Lock screen |
| `Mod+N` | `fathom notifications` | Notification center |
| `Mod+S` | `fathom panel quicksettings` | Quick settings |
| `Mod+Shift+S` | `fathom settings` | Settings |
| `Print` | `fathom screenshot region` | Region screenshot |
| `Ctrl+Print` / `Alt+Print` | `fathom screenshot screen` / `window` | Screen / window screenshot |
| `Mod+Print` | `fathom screenshot panel` | Capture panel |

Bar tips: scroll workspaces or volume, middle-click volume to mute or media to play/pause, right-click the bell for Do Not Disturb.

## Configuration & Notes

- Settings are stored in `~/.config/fathom/config.json` and hot-reload on edit. Environment variables: `FATHOM_CONFIG_DIR`, `FATHOM_OUTPUT`, `FATHOM_PAUSE`.
- **Brightness** supports internal panels via sysfs/logind (no external DDC/CI).
- **Clipboard** stores text only, in memory (nothing written to disk).
- **Weather** requires setting a location in **Settings → General** (no auto-detection).
- Only one notification daemon and one polkit agent can run per session; stop conflicting ones if notifications or password prompts don't appear.

## Troubleshooting

- **Logs:** `qs -p ~/.local/share/fathom log`, or run `fathom run` in a terminal.
- **Stuck lock screen:** switch to a TTY (`Ctrl+Alt+F2`), run `pkill -f "qs -p"`, and launch a locker or exit the compositor (`niri msg action quit` / `hyprctl dispatch exit`).
- **Gray desktop:** enable **Settings → Wallpaper → Draw the wallpaper** (on niri, also enable managed decorations so workspace backgrounds are transparent).
- **Reset:** **Settings → Config → Reset** (saves a `.bak`), or delete `~/.config/fathom/config.json` and restart.

## Licenses

Fathom: [MIT](LICENSE). Inter Tight & Silkscreen: SIL OFL (`assets/fonts/OFL-*.txt`). Lucide icons: ISC (`assets/fonts/LICENSE-lucide.txt`).
