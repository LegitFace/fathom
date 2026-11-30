#!/usr/bin/env bash
# Dev only: regenerate assets/emoji.json (the launcher's ":" emoji picker) from Unicode's
# emoji-test.txt. Fully-qualified emoji only, without skin-tone variants.
set -eu
DIR=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
curl -sfL --max-time 30 https://unicode.org/Public/emoji/latest/emoji-test.txt -o "$tmp"
python3 - "$tmp" "$DIR/assets/emoji.json" <<'PY'
import json, re, sys
out, group = [], ""
for line in open(sys.argv[1], encoding="utf-8"):
    if line.startswith("# group:"):
        group = line.split(":", 1)[1].strip()
        continue
    m = re.match(r"^[0-9A-F ]+;\s*fully-qualified\s*#\s*(\S+)\s+E[\d.]+\s+(.+)$", line)
    if not m or "skin tone" in m.group(2) or group == "Component":
        continue
    out.append([m.group(1), m.group(2), group])
json.dump(out, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print(len(out), "emoji")
PY
