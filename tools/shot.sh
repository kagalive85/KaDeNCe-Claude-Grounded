#!/bin/bash
# tools/shot.sh "x,z,up,yaw,pitch,day,out.jpg" ... ; W/H/FR/GI env
export DISPLAY=:7; cd "$(dirname "$0")/../game"
timeout ${T:-170} godot --audio-driver Dummy --path . --resolution ${W:-960}x${H:-540} --windowed res://shot.tscn -- "$@" 2>&1 | grep -E 'rror|SHOT|line [0-9]|at:' | sort | uniq -c | sort -rn | head -${N:-24}
