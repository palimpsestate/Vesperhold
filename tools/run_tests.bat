@echo off
setlocal
set "PROJECT_ROOT=%~dp0.."
set "GODOT_EXE=%GODOT_EXE%"
if "%GODOT_EXE%"=="" set "GODOT_EXE=godot"

"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --editor --quit
if errorlevel 1 exit /b %ERRORLEVEL%

for %%T in (test_sunlight_model test_vampire_rules test_settlement_model test_vampire_codex test_codex_ui_smoke test_lifestyle_progression test_vampire_pawn test_camera_controller test_character_creation_smoke test_scene_smoke) do (
  "%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --script "res://tests/%%T.gd"
  if errorlevel 1 exit /b %ERRORLEVEL%
)

"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --quit-after 3
exit /b %ERRORLEVEL%
