@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Fix_Map3_Dialogue_Apostrophes.ps1"
if errorlevel 1 (
    echo Patch failed. Check the error above.
    pause
    exit /b 1
)
pause
