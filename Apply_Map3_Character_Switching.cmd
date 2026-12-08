@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Apply_Map3_Character_Switching.ps1"
exit /b %errorlevel%
