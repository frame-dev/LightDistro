@echo off
setlocal
call "%~dp0build.cmd" -InstallWsl
set "result=%errorlevel%"
if not "%result%"=="0" pause
exit /b %result%
