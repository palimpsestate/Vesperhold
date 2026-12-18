param(
    [string]$Godot = "godot"
)

$ProjectRoot = Split-Path -Parent $PSScriptRoot

& $Godot --headless --path $ProjectRoot --editor --quit
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $Godot --headless --path $ProjectRoot --script "res://tests/test_sunlight_model.gd"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $Godot --headless --path $ProjectRoot --script "res://tests/test_scene_smoke.gd"
exit $LASTEXITCODE
