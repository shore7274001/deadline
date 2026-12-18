@echo off
setlocal
cd /d "%~dp0"
set "engine=%USERPROFILE%\Documents\Codex\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%engine%" set "engine=godot.exe"
if not exist "%engine%" (
  where.exe godot.exe >nul 2>&1
  if errorlevel 1 (
    echo Open project.godot with Godot 4.7.2 and press F5.
    pause
    exit /b 1
  )
)
if not exist ".godot\imported" "%engine%" --headless --import --path .
start "" "%engine%" --path .
