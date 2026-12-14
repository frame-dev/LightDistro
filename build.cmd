@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\build-windows.ps1" %*
set "result=%errorlevel%"
if "%~1"=="" pause
exit /b %result%
