@echo off
setlocal
set "GAME=%~dp0Shouwang_Yongchang"
where godot.exe >nul 2>nul
if not errorlevel 1 (
    start "" godot.exe --path "%GAME%"
    exit /b
)
for /d %%D in ("%USERPROFILE%\Downloads\Godot*") do (
    for %%G in ("%%~fD\Godot*win64.exe") do (
        if exist "%%~fG" (
            start "" "%%~fG" --path "%GAME%"
            exit /b
        )
    )
)
echo Open Shouwang_Yongchang\project.godot in Godot 4.7.2 and press F5.
pause
