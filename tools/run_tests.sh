#!/usr/bin/env sh
set -eu
PROJECT_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"

"$GODOT_BIN" --headless --path "$PROJECT_ROOT" --editor --quit
for test_name in \
  test_sunlight_model \
  test_vampire_rules \
  test_settlement_model \
  test_vampire_codex \
  test_codex_ui_smoke \
  test_lifestyle_progression \
  test_vampire_pawn \
  test_camera_controller \
  test_character_creation_smoke \
  test_scene_smoke
do
  "$GODOT_BIN" --headless --path "$PROJECT_ROOT" --script "res://tests/$test_name.gd"
done
"$GODOT_BIN" --headless --path "$PROJECT_ROOT" --quit-after 3
