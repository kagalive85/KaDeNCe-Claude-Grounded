#!/bin/bash
# tools/play.sh "steps,comma,separated" : runs the scripted playthrough headless-ish and prints errors and results. Pictures land in $OUT.
[ "${CUT:-1}" = 0 ] && unset NOCUT || export NOCUT=1   # CUT=0 plays the opening
export DISPLAY=:7 KDN_WINDOW=1 STEPS="$1" OUT="${OUT:-/tmp/kdn}"; mkdir -p "$OUT"; cd "$(dirname "$0")/../game"
timeout ${T:-150} godot --audio-driver Dummy --path . ${HL:+--headless} --resolution ${W:-1280}x${H:-720} --windowed -- --auto > "$OUT/log.txt" 2>&1; echo "exit $?"
grep -vE '[Ll]eaked|still in use|PagedAll|^   at: |^\s*$|Vulkan|Godot Engine|OpenGL|^\s+(GDScript backtrace|C\+\+)' "$OUT/log.txt" | sed -E 's/@[0-9]+//g' | awk '{c[$0]++; if(c[$0]==1) o[++n]=$0} END{for(i=1;i<=n;i++) print (c[o[i]]>1?c[o[i]]"x ":"") o[i]}' | cut -c1-260 | head -${N:-60}
