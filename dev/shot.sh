#!/usr/bin/env bash
# Dev only: run fathom on the focused output, optionally call an IPC action, screenshot, crop.
# usage: dev/shot.sh out.png "x,y,w,h" [ipc target fn [args]]
set -u
# Runs from a synced copy: a different path means a different Quickshell instance, so this can
# never talk to (or kill) a Fathom you're running from the real folder.
src="$(cd "$(dirname "$0")/.." && pwd)"
rsync -a --delete "$src/" /tmp/fathom-dev-shell/
cd /tmp/fathom-dev-shell
out=$1; crop=$2; shift 2
out_name=$(niri msg --json focused-output | python3 -c 'import json,sys;print(json.load(sys.stdin)["name"])')
export FATHOM_DEV_OVERLAY=1 FATHOM_OUTPUT=$out_name FATHOM_TRY=1 FATHOM_CONFIG_DIR=${FATHOM_CONFIG_DIR:-/tmp/fathom-dev-cfg}
qs -p . > /tmp/fathom-dev.log 2>&1 &
pid=$!
sleep 2.5
[ $# -gt 0 ] && { qs -p . ipc call "$@"; sleep 0.9; }
rm -f /tmp/fathom-shot-full.png
niri msg action screenshot-screen --write-to-disk true --show-pointer false --path /tmp/fathom-shot-full.png >/dev/null
# niri writes asynchronously; don't read last run's file.
for _ in $(seq 40); do [ -s /tmp/fathom-shot-full.png ] && break; sleep 0.1; done; sleep 0.3
kill $pid; wait $pid 2>/dev/null
python3 - "$crop" "$out" <<'PY'
import sys
from PIL import Image
im=Image.open("/tmp/fathom-shot-full.png")
if sys.argv[1]:
    x,y,w,h=map(int,sys.argv[1].split(",")); im=im.crop((x,y,x+w,y+h))
im.save(sys.argv[2])
print(im.size)
PY
grep -E 'WARN|ERROR|error' /tmp/fathom-dev.log | grep -v 'notification server\|Registration will\|config.json failed' | head -20
