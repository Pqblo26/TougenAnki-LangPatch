@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update-translations.ps1" %*
pause
