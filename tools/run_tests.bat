@echo off
setlocal
set "PROJECT_ROOT=%~dp0.."
set "GODOT_EXE=%GODOT_EXE%"
if "%GODOT_EXE%"=="" set "GODOT_EXE=godot"

"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --editor --quit
if errorlevel 1 exit /b %ERRORLEVEL%

"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --script "res://tests/test_sunlight_model.gd"
if errorlevel 1 exit /b %ERRORLEVEL%

"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --script "res://tests/test_scene_smoke.gd"
exit /b %ERRORLEVEL%
