param(
    [string]$Godot = "godot"
)

$ProjectRoot = Split-Path -Parent $PSScriptRoot
& $Godot --headless --path $ProjectRoot --editor --quit
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$Tests = @(
    "test_sunlight_model",
    "test_vampire_rules",
    "test_settlement_model",
    "test_vampire_codex",
    "test_codex_ui_smoke",
    "test_lifestyle_progression",
    "test_vampire_pawn",
    "test_camera_controller",
    "test_character_creation_smoke",
    "test_scene_smoke"
)

foreach ($Test in $Tests) {
    & $Godot --headless --path $ProjectRoot --script "res://tests/$Test.gd"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

& $Godot --headless --path $ProjectRoot --quit-after 3
exit $LASTEXITCODE
