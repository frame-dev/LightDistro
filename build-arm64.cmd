@echo off
setlocal
call "%~dp0build.cmd" -Arm64 %*
set "result=%errorlevel%"
if "%~1"=="" pause
exit /b %result%
