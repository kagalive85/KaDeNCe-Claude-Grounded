#!/bin/bash
export DISPLAY=:7; cd "$(dirname "$0")/../game"
timeout ${T:-110} godot --audio-driver Dummy --path . --windowed res://gallery.tscn -- "$@" 2>&1 | grep -vE 'icon|image_loader' | grep -E 'rror|SHEET|no mesh|at:|:[0-9]+' | sort | uniq -c | sort -rn | head -24
