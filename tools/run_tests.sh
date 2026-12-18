#!/usr/bin/env sh
set -eu
PROJECT_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
"$GODOT_BIN" --headless --path "$PROJECT_ROOT" --editor --quit
"$GODOT_BIN" --headless --path "$PROJECT_ROOT" --script res://tests/test_sunlight_model.gd
"$GODOT_BIN" --headless --path "$PROJECT_ROOT" --script res://tests/test_scene_smoke.gd
