@echo off
setlocal
set "RAINLINE_PROJECT=%~dp0game"
if not defined GODOT_EXE if exist "%~dp0build\Windows\Rainline-runtime.exe" set "GODOT_EXE=%~dp0build\Windows\Rainline-runtime.exe"
if not defined GODOT_EXE if exist "%~dp0godot.exe" set "GODOT_EXE=%~dp0godot.exe"
if not defined GODOT_EXE for %%I in (godot.exe) do set "GODOT_EXE=%%~$PATH:I"
if not exist "%GODOT_EXE%" (
    echo Godot 4.7.2 was not found. See README.md for setup.
    pause
    exit /b 1
)

if not exist "%RAINLINE_PROJECT%\.godot\global_script_class_cache.cfg" (
    echo Preparing Rainline assets for the first launch...
    start "" /wait "%GODOT_EXE%" --headless --audio-driver Dummy --path "%RAINLINE_PROJECT%" --import
    if errorlevel 1 (
        echo Godot failed to import the Rainline project.
        pause
        exit /b 1
    )
)
start "" /D "%RAINLINE_PROJECT%" "%GODOT_EXE%" --path "%RAINLINE_PROJECT%" %*
