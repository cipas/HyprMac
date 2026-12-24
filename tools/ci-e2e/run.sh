#!/bin/bash
# run.sh <label> <app>: starts one build, runs the hold test, stops it
set -u
dir=build/e2e; label=$1; app=$2
bin="$app/Contents/MacOS/HyprMac Debug"
"$bin" --check-accessibility
open "$app"; sleep 8
pgrep -fl "HyprMac Debug" || echo "HyprMac is not running"
screencapture -x "$dir/$label-start.png"
"$dir/drive" "$label" "$PWD/$dir" 2>&1 | tee "$dir/$label.txt"
screencapture -x "$dir/$label-end.png"
pkill -TERM -f "Contents/MacOS/HyprMac Debug"; sleep 3
cp ~/Library/Logs/HyprMac/com.zachgray.HyprMac.debug.log "$dir/$label-hyprmac.log" 2>/dev/null
rm -f ~/Library/Logs/HyprMac/*.log
exit 0
