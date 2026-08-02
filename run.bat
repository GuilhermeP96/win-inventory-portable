@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>nul
set "PYTHONUTF8=1"
set "DOTNET_CLI_UI_LANGUAGE=en-US"

set "ROOT=%~dp0"

if "%~1"=="" goto :menu
set "CMD=%~1"
shift
goto :run

:menu
echo ================================================
echo   Windows Inventory Portable
echo ================================================
echo [1] all      - Full pipeline (setup+collect+normalize+sales)
echo [2] setup    - Prepare tools and dependencies
echo [3] collect  - Collect machine data
echo [4] winpe    - Collect using WinPE-compatible mode
echo [5] normalize- Build canonical JSON and JS
echo [6] sales    - Generate PT-BR/EN/Markdown texts
echo [7] diagnose - Show environment diagnostics
echo [8] web      - Open local HTML dashboard
echo.
set /p CHOICE=Select option (1-8):
if "%CHOICE%"=="1" set "CMD=all"
if "%CHOICE%"=="2" set "CMD=setup"
if "%CHOICE%"=="3" set "CMD=collect"
if "%CHOICE%"=="4" set "CMD=winpe"
if "%CHOICE%"=="5" set "CMD=normalize"
if "%CHOICE%"=="6" set "CMD=sales"
if "%CHOICE%"=="7" set "CMD=diagnose"
if "%CHOICE%"=="8" set "CMD=web"
if not defined CMD (
  echo Invalid option.
  exit /b 1
)

:run
if not exist "%ROOT%scripts\launcher.ps1" (
  echo ERROR: scripts\launcher.ps1 not found.
  echo Check project integrity and try again.
  exit /b 2
)

powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%ROOT%scripts\launcher.ps1" -Command "%CMD%" %*
set "EC=%ERRORLEVEL%"
if "%EC%"=="0" (
  echo.
  echo Completed successfully.
) else (
  echo.
  echo Failed with code %EC%.
)
exit /b %EC%
