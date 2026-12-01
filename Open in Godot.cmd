@echo off
setlocal
set "GALLERY_EDITOR=%~dp0.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe"
if exist "%GALLERY_EDITOR%" (
    start "" "%GALLERY_EDITOR%" --editor --path "%~dp0." res://game/shift.tscn
    exit /b
)
where godot.exe >nul 2>nul
if not errorlevel 1 (
    start "" godot.exe --editor --path "%~dp0." res://game/shift.tscn
    exit /b
)
echo Open project.godot in the Godot 4.6 editor.
pause
