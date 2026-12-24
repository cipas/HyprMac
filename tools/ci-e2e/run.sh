#!/bin/bash
# run.sh <label> <app>: starts one build, runs the hold test, stops it
set -u
dir=build/e2e; label=$1; app=$2
bin="$app/Contents/MacOS/HyprMac Debug"
"$bin" --check-accessibility
open "$app"; sleep 15
grep -h "event tap" ~/Library/Logs/HyprMac/*.log
pgrep -fl "HyprMac Debug" || echo "HyprMac is not running"
screencapture -x "$dir/$label-start.png"
"$dir/drive" "$label" "$PWD/$dir" 2>&1 | tee "$dir/$label.txt"
screencapture -x "$dir/$label-end.png"
# a backlog holds main, so the old build can take long to quit
pkill -TERM -f "Contents/MacOS/HyprMac Debug"
for i in $(seq 120); do pgrep -f "Contents/MacOS/HyprMac Debug" >/dev/null || break; sleep 0.5; done
echo "quit after about $((i / 2)) s"
pgrep -fl "Contents/MacOS/HyprMac Debug" && pkill -KILL -f "Contents/MacOS/HyprMac Debug"
cat ~/Library/Logs/HyprMac/*.log > "$dir/$label-hyprmac.log"
rm -f ~/Library/Logs/HyprMac/*.log
echo "--- $label log: $(wc -l < "$dir/$label-hyprmac.log") lines"
grep -E 'hotkey|matched|resizeDirection|tap|refused|focus|trusted|SIGTERM|instance' "$dir/$label-hyprmac.log" | cut -c1-240 | head -90
"$dir/readvideo" "$dir/$label.mov"
exit 0
