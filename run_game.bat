@echo off
setlocal
set "GAME_ROOT=%~dp0"
set "LOCAL_USER=%GAME_ROOT%.localdata\AppData"
if not exist "%LOCAL_USER%\Roaming" mkdir "%LOCAL_USER%\Roaming"
if not exist "%LOCAL_USER%\Local" mkdir "%LOCAL_USER%\Local"
set "APPDATA=%LOCAL_USER%\Roaming"
set "LOCALAPPDATA=%LOCAL_USER%\Local"

if exist "%GAME_ROOT%build\PixelSurvivalGodot.exe" if exist "%GAME_ROOT%build\PixelSurvivalGodot.pck" (
    start "" "%GAME_ROOT%build\PixelSurvivalGodot.exe"
    exit /b 0
)

set "GAME_ENGINE=%GAME_ROOT%..\ps2_research\tools\godot\Godot_v4.3-stable_win64.exe"
if exist "%GAME_ENGINE%" (
    start "" "%GAME_ENGINE%" --path "%GAME_ROOT%."
    exit /b 0
)

echo Godot 4.3 engine not found. Open project.godot with Godot 4.3 or newer.
pause
exit /b 1
