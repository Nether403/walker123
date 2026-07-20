#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
GODOT="${GODOT:-godot}"
if [[ -x "$ROOT/tools/Godot_v4.3-stable_linux.x86_64" ]]; then
  GODOT="$ROOT/tools/Godot_v4.3-stable_linux.x86_64"
fi
exec "$GODOT" --headless --path "$ROOT" -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit "$@"
