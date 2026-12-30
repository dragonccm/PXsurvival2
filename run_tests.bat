@echo off
setlocal
set "GAME_ROOT=%~dp0"
set "LOCAL_USER=%GAME_ROOT%.localdata\AppData"
if not exist "%LOCAL_USER%\Roaming" mkdir "%LOCAL_USER%\Roaming"
if not exist "%LOCAL_USER%\Local" mkdir "%LOCAL_USER%\Local"
set "APPDATA=%LOCAL_USER%\Roaming"
set "LOCALAPPDATA=%LOCAL_USER%\Local"
set "GAME_ENGINE=%GAME_ROOT%..\ps2_research\tools\godot\Godot_v4.3-stable_win64_console.exe"
if not exist "%GAME_ENGINE%" set "GAME_ENGINE=godot"
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/smoke_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/input_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/original_assets_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/original_catalog_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/original_runtime_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/native_combat_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/craft_queue_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/hatch_rewards_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/pet_companion_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/pet_support_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/original_audio_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/resource_support_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/accessory_equipment_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/ring_passives_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/status_effects_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/consumables_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/magic_weapons_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/projectile_weapons_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/staff_projectiles_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/projectile_knockback_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/weapon_knockback_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/healing_staffs_test.gd
if errorlevel 1 exit /b 1
"%GAME_ENGINE%" --headless --path "%GAME_ROOT%." --script res://tests/weapon_crit_test.gd
exit /b %errorlevel%
