#!/usr/bin/env bash
# Dev only: render demo scenes of the real shell to dev/out/*.webp (for docs, release notes),
# on one output, without taking focus. Covers that output for a couple of minutes.
# Needs python3-pillow. usage: dev/shots.sh <output>
set -u
OUT=${1:?usage: dev/shots.sh <output>}
SRC=$(cd "$(dirname "$0")/.." && pwd)
D=/tmp/fathom-showcase
DEST=$SRC/dev/out
CFG=/tmp/fathom-showcase-cfg
TMP=/tmp/fathom-showcase-png
rm -rf "$D" "$TMP"; mkdir -p "$TMP" "$DEST" "$CFG"
rsync -a --exclude site "$SRC/" "$D/"
cp "$SRC/dev/showcase.qml" "$D/showcase.qml"
# Capture scene: a staged selection, set after the frame is frozen.
python3 - "$D/modules/capture/Selector.qml" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
s = s.replace("    MouseArea {\n        anchors.fill: parent\n        hoverEnabled: true",
    "    Timer { running: true; interval: 1200; onTriggered: { win.sx = win.width / 2 - 200; win.sy = 80; win.sw = 400; win.sh = 480; win.cursor = Qt.point(win.width / 2 + 200, 560); } }\n"
    "    MouseArea {\n        anchors.fill: parent\n        hoverEnabled: true", 1)
open(p, "w").write(s)
PY
# Where the bar lands on this output: below a strip another bar reserves (niri doesn't report
# exclusive zones, so assume 40 px when a foreign top bar is present; override with BAR_Y=<px>).
if [ -z "${BAR_Y:-}" ]; then
    BAR_Y=0
    niri msg --json layers | python3 -c "
import json,sys
ls=json.load(sys.stdin)
sys.exit(0 if any(l.get('output')=='$OUT' and l.get('layer')=='Top' and 'fathom' not in l.get('namespace','') for l in ls) else 1)" && BAR_Y=40
fi
export BAR_Y

# Demo config: a bar without window titles or tray, the Contour wallpaper without grain, and no
# blur (niri's blur shows the real wallpaper behind the bar, not the demo one).
config() {   # preset -> config dir
    mkdir -p "$CFG/$1"
    cat > "$CFG/$1/config.json" <<JSON
{ "appearance": { "palette": "$1", "blur": false },
  "wallpaper": { "grain": 0 },
  "bar": { "left": ["launcher", "workspaces"], "center": ["clock"],
           "right": ["resources", "network", "audio", "mic", "notifications", "quicksettings", "power"] },
  "lock": { "media": false, "greeting": "Welcome back", "layout": "corner", "clockStyle": "split" },
  "visualizer": { "onLock": false },
  "general": { "statsInterval": 500 } }
JSON
    echo "$CFG/$1"
}

shoot() {   # scene seconds [preset] [file name]
    local cfg; cfg=$(config "${3:-signal}")
    dbus-run-session -- bash -c '
        SCENE='"$1"' OUT='"$OUT"' BAR_Y='"$BAR_Y"' FATHOM_DEV_NOFOCUS=1 USER=you FATHOM_DEV_OVERLAY=1 FATHOM_CONFIG_DIR='"$cfg"' qs -p '"$D"'/showcase.qml >/dev/null 2>&1 & q=$!
        sleep 2
        if [ '"$1"' = notifs ]; then
            notify-send -a Firefox "Download finished" "fathom-0.1.tar.gz · 2.4 MB" -A open=Open &
            sleep 0.3; notify-send -a Discord "Maya" "are we still on for tonight? the build is green" &
            sleep 0.3; notify-send -a Calendar -u critical "Standup in 5 minutes" "Room 2 · weekly sync" &
            sleep 0.3; notify-send -a Steam "Download complete" "Your game is ready to play" &
        fi
        sleep '"$2"'
        '"$SRC"'/dev/cap.sh '"$OUT"' '"$TMP"'/'"${4:-$1}"'.png
        kill $q' >/dev/null 2>&1
}

for s in desktop launcher quick notifs power settings lock; do shoot $s 3; done
shoot capture 6
for p in signal abyss ember tide violet moss rose dune glacier mono; do shoot desktop 3 $p theme-$p; done

rm -f "$DEST"/*.webp
python3 - "$TMP" "$DEST" <<'PY'
import os, sys
from PIL import Image
tmp, dest = sys.argv[1], sys.argv[2]
bar_y = int(os.environ.get("BAR_Y") or 0)   # trim any strip reserved by another bar
for f in sorted(os.listdir(tmp)):
    im = Image.open(f"{tmp}/{f}").convert("RGB")
    if not f.startswith("lock"):
        im = im.crop((0, bar_y, im.width, im.height))
    im.save(f"{dest}/{f[:-4]}.webp", quality=92, method=6)
print("wrote", sorted(os.listdir(dest)))
PY
