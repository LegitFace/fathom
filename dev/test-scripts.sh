#!/usr/bin/env bash
# Checks the scripts that edit other programs' config files, against throwaway copies in a temp
# folder: nothing of yours is touched. Run it after changing bin/app-themes, bin/niri-includes or bin/fathom.
set -u
bin=$(cd "$(dirname "$0")/../bin" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export XDG_CONFIG_HOME=$T/config XDG_STATE_HOME=$T/state
# app-themes also changes the GTK dark/light preference and signals running apps: not from a test.
mkdir -p "$T/stubs"; for c in gsettings pkill; do printf '#!/bin/sh\n' > "$T/stubs/$c"; chmod +x "$T/stubs/$c"; done
export PATH=$T/stubs:$PATH
export BG=#050506 BG2=#101012 FG=#f3f3f0 MUTE=#8b8b94 ACCENT=#ff5a2a ACCENT2=#3dff9a ON_ACCENT=#050506 DANGER=#ff2a2a LIGHT=0
fails=0
ok() { if "${@:2}"; then echo "ok    $1"; else echo "FAIL  $1"; fails=$((fails + 1)); fi; }

# A config that is a symlink into a dotfiles folder, like stow or chezmoi make them.
linked() { mkdir -p "$T/dotfiles" "$(dirname "$2")"; printf '%s' "$1" > "$T/dotfiles/$(basename "$2")"; ln -s "$T/dotfiles/$(basename "$2")" "$2"; }

# app-themes, an appended line (foot): on, the user edits the file, off.
foot=$XDG_CONFIG_HOME/foot/foot.ini
linked $'[main]\nfont=monospace:size=11\n' "$foot"
"$bin/app-themes" foot on
ok "foot: on adds the include" grep -q 'fathom.ini' "$foot"
sed -i --follow-symlinks 's/size=11/size=14/' "$foot"
"$bin/app-themes" foot off
ok "foot: off removes the include" bash -c '! grep -q fathom.ini "$1"' _ "$foot"
ok "foot: off keeps the later edit" grep -q 'size=14' "$foot"
ok "foot: still a symlink" test -L "$foot"
ok "foot: no leftovers" bash -c '! ls "$1"/*fathom* >/dev/null 2>&1' _ "$(dirname "$foot")"

# app-themes, replaced values (qt6ct): on, the user edits the file, off.
qt=$XDG_CONFIG_HOME/qt6ct/qt6ct.conf
linked $'[Appearance]\ncolor_scheme_path=/usr/share/qt6ct/colors/airy.conf\ncustom_palette=false\nstyle=Fusion\n' "$qt"
"$bin/app-themes" qt on
ok "qt: on points at Fathom's colours" grep -q 'colors/fathom.conf' "$qt"
sed -i --follow-symlinks 's/style=Fusion/style=Breeze/' "$qt"
"$bin/app-themes" qt off
ok "qt: off puts the old scheme back" grep -q 'airy.conf' "$qt"
ok "qt: off keeps the later edit" grep -q 'style=Breeze' "$qt"
ok "qt: still a symlink" test -L "$qt"

# app-themes, the same line changed by both: nothing may be lost.
"$bin/app-themes" qt on
sed -i --follow-symlinks 's|^color_scheme_path=.*|color_scheme_path=/mine.conf|' "$qt"
"$bin/app-themes" qt off 2>/dev/null
ok "qt conflict: original is back" grep -q 'airy.conf' "$qt"
ok "qt conflict: the user's version is kept aside" grep -q '/mine.conf' "$qt.fathom-off"

# app-themes, a gtk.css that didn't exist before.
"$bin/app-themes" gtk on >/dev/null 2>&1; "$bin/app-themes" gtk off >/dev/null 2>&1
ok "gtk: off leaves no import behind" bash -c '! grep -rq fathom "$1"/gtk-4.0 2>/dev/null' _ "$XDG_CONFIG_HOME"

# niri-includes: fix moves the include to the end, through a symlink, and check then finds nothing after it.
niri=$XDG_CONFIG_HOME/niri
linked $'include "fathom.kdl"\ninclude "other.kdl"\n' "$niri/config.kdl"
echo 'layout { focus-ring { width 4; } }' > "$niri/other.kdl"
ok "niri: check reports the override" bash -c '"$1" check "$2" | grep -qx "override other.kdl"' _ "$bin/niri-includes" "$niri"
"$bin/niri-includes" fix "$niri" >/dev/null
ok "niri: fix puts the include last" bash -c '[ "$(tail -n1 "$1")" = "include optional=true \"fathom.kdl\"" ]' _ "$niri/config.kdl"
ok "niri: nothing overrides it now" bash -c '! "$1" check "$2" | grep -q override' _ "$bin/niri-includes" "$niri"
ok "niri: still a symlink" test -L "$niri/config.kdl"
ok "niri: backup made" bash -c 'ls "$1"/fathom/config.kdl.*.bak >/dev/null' _ "$XDG_STATE_HOME"

# fathom try --binds, with a stand-in for qs that writes the binds file and exits like "Exit Fathom":
# the borrowed include must be gone afterwards and config.kdl unchanged, still through its symlink.
cat > "$T/stubs/qs" <<'STUB'
#!/bin/sh
case " $* " in *" ipc "*|*" kill "*) exit 1 ;; esac
echo 'binds {}' > "$XDG_CONFIG_HOME/niri/fathom-binds.kdl"; sleep 0.3
STUB
chmod +x "$T/stubs/qs"
rm -rf "$niri" "$T/dotfiles/config.kdl"; linked $'input {}\nbinds {}' "$niri/config.kdl"     # no final newline, on purpose
cp "$T/dotfiles/config.kdl" "$T/before.kdl"
NIRI_SOCKET=x FATHOM_PAUSE=no-such-bar "$bin/fathom" try --binds >/dev/null 2>&1
ok "try: config.kdl is back byte for byte" cmp -s "$T/before.kdl" "$niri/config.kdl"
ok "try: still a symlink" test -L "$niri/config.kdl"
ok "try: borrowed binds file removed" test ! -e "$niri/fathom-binds.kdl"
# Already installed (config.kdl includes the binds file): try must leave both alone.
printf '\ninclude optional=true "fathom-binds.kdl"\n' >> "$niri/config.kdl"; cp "$T/dotfiles/config.kdl" "$T/before.kdl"
NIRI_SOCKET=x FATHOM_PAUSE=no-such-bar "$bin/fathom" try --binds >/dev/null 2>&1
ok "try, installed: config.kdl untouched" cmp -s "$T/before.kdl" "$niri/config.kdl"
ok "try, installed: binds file kept" test -e "$niri/fathom-binds.kdl"

# fathom update, against a throwaway local bare repo and clone.
git init -q --bare "$T/origin.git"
git clone -q "$T/origin.git" "$T/work"
mkdir -p "$T/work/bin"; cp "$bin/fathom" "$T/work/bin/fathom"; echo v1 > "$T/work/ver"
git -C "$T/work" add -A && git -C "$T/work" -c user.name=t -c user.email=t@t commit -qm init && git -C "$T/work" push -q origin HEAD
git clone -q "$T/origin.git" "$T/clone"
ok "update: already up to date" bash -c '"$1/bin/fathom" update | grep -q "already up to date"' _ "$T/clone"
echo v2 > "$T/work/ver" && git -C "$T/work" -c user.name=t -c user.email=t@t commit -qam bump && git -C "$T/work" push -q origin HEAD
"$T/clone/bin/fathom" update >/dev/null 2>&1
ok "update: pulls new commit" grep -qx v2 "$T/clone/ver"
echo dirty >> "$T/clone/ver"
ok "update: refuses dirty tree" bash -c '! "$1/bin/fathom" update >/dev/null 2>&1' _ "$T/clone"

# fathom install --yes / uninstall on symlinked niri config.kdl and Hyprland hyprland.lua.
rm -rf "$niri" "$T/dotfiles/config.kdl"; linked $'input {}\nbinds {}\n' "$niri/config.kdl"
cp "$T/dotfiles/config.kdl" "$T/before-install.kdl"
HOME=$T/home NIRI_SOCKET=x HYPRLAND_INSTANCE_SIGNATURE= "$bin/fathom" install --yes >/dev/null
ok "install niri: link created" test -L "$T/home/.local/bin/fathom"
ok "install niri: block added" grep -q '^// fathom:begin$' "$niri/config.kdl"
ok "install niri: still a symlink" test -L "$niri/config.kdl"
HOME=$T/home NIRI_SOCKET=x HYPRLAND_INSTANCE_SIGNATURE= "$bin/fathom" install --yes >/dev/null
ok "install niri: idempotent" bash -c '[ "$(grep -c "^// fathom:begin$" "$1")" = 1 ]' _ "$niri/config.kdl"
touch "$niri/fathom.kdl" "$niri/fathom-binds.kdl"
HOME=$T/home "$bin/fathom" uninstall >/dev/null
ok "uninstall niri: config.kdl restored byte for byte" cmp -s "$T/before-install.kdl" "$niri/config.kdl"
ok "uninstall niri: still a symlink" test -L "$niri/config.kdl"
ok "uninstall niri: link and generated files removed" bash -c '[ ! -e "$1" ] && [ ! -e "$2/fathom.kdl" ] && [ ! -e "$2/fathom-binds.kdl" ]' _ "$T/home/.local/bin/fathom" "$niri"

hypr=$XDG_CONFIG_HOME/hypr
linked $'hl.config({})\n' "$hypr/hyprland.lua"
cp "$T/dotfiles/hyprland.lua" "$T/before-hypr.lua"
HOME=$T/home NIRI_SOCKET= HYPRLAND_INSTANCE_SIGNATURE=x "$bin/fathom" install --yes >/dev/null
ok "install hypr: block added" grep -q 'pcall(require, "fathom")' "$hypr/hyprland.lua"
touch "$hypr/fathom.lua"
HOME=$T/home "$bin/fathom" uninstall >/dev/null
ok "uninstall hypr: hyprland.lua restored byte for byte" cmp -s "$T/before-hypr.lua" "$hypr/hyprland.lua"
ok "uninstall hypr: fathom.lua removed" test ! -e "$hypr/fathom.lua"

echo; [ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
