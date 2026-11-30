#!/usr/bin/env bash
# Dev only: capture an output to a PNG without focusing it. usage: dev/cap.sh <output> <file>
ONLY=$1 FILE=$2 timeout 8 qs -p "$(dirname "$0")/../bin/grab.qml" >/dev/null 2>&1
