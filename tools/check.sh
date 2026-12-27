#!/bin/bash
# Parse every script and shader, print each distinct error once, root causes first. Usage: check.sh [file filter]
cd "$(dirname "$0")/../game"; timeout 60 godot --headless --path . -s ../tools/godot/check.gd 2>&1 | sed 's/\x1b\[[0-9;]*m//g' > /tmp/kdn_check.txt
grep -A1 -E "SCRIPT ERROR|SHADER ERROR" /tmp/kdn_check.txt | grep -vE '^--' | paste - - | sed -E 's/SCRIPT ERROR: Parse Error: //; s/ +at: GDScript::reload \(res:\/\/scripts\//  @ /; s/\)$//' | sort -u | grep -E "${1:-.}" | grep -vE 'Could not (resolve|parse global)|Identifier not found: (DB|G)\b' > /tmp/kdn_err.txt; wc -l < /tmp/kdn_err.txt; head -${2:-60} /tmp/kdn_err.txt
