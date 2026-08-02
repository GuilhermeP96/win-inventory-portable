@echo off
setlocal
set "ROOT=%~dp0"
call "%ROOT%run.bat" winpe %*
exit /b %ERRORLEVEL%
