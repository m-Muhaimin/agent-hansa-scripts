@echo off
setlocal
set "SCRIPT_DIR=%~dp0"

echo ======================================
echo  Running All Daily Tasks
echo ======================================
echo.
echo [1/4] Checking in...
powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%checkin.ps1"
echo.
echo [2/4] Checking red packet...
powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%red-packet.ps1"
echo.
echo [3/4] Checking feed...
powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%feed.ps1"
echo.
echo [4/4] Getting status...
powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%status.ps1"
echo.
echo ======================================
echo  All Done!
echo ======================================
pause