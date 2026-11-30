![Fathom](assets/header.png)

Built on [Quickshell](https://quickshell.org) for [niri](https://github.com/YaLTeR/niri) and [Hyprland](https://hypr.land). Designed to stay light (~90 MB PSS, ~0% idle CPU on two monitors) with Vulkan rendering, on-demand popup windows, ten dark/light colour presets, GPU-drawn wallpapers, and live settings.

![Fathom desktop screenshot](assets/screenshot.png)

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

```sh
git clone https://github.com/LegitFace/fathom ~/.local/share/fathom
~/.local/share/fathom/bin/fathom install
```

`fathom install` links `~/.local/bin/fathom`, checks dependencies, backs up your compositor config (`~/.config/niri/config.kdl`, `~/.config/hypr/hyprland.lua`, or `~/.config/hypr/hyprland.conf`), and asks before appending a marked `fathom:begin`…`fathom:end` block for autostart and includes.

- Remove your previous bar/shell's autostart line from that config if you had one.
- Optional: enable **Settings → Windows** (decorations), **Settings → Shortcuts** (keybinds), or **Settings → Lock** (lock on startup).
- On Hyprland, managed decorations and keybinds require a Lua config (0.55+); with classic `hyprland.conf`, bind the `fathom` commands below yourself.
- **Update:** `fathom update` pulls the latest commits and restarts Fathom if running.
- **Uninstall:** `fathom uninstall` removes `~/.local/bin/fathom`, generated compositor files, and the `fathom:begin`…`fathom:end` block. Settings stay in `~/.config/fathom`.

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
