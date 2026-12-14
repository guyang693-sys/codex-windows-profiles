@echo off
setlocal

if "%~1"=="" (
    echo Usage: Start-CodexProfile.cmd ^<profile-name^>
    echo Example: Start-CodexProfile.cmd work
    exit /b 2
)

set "SCRIPT_DIR=%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Start-CodexProfile.ps1" -Name "%~1"
exit /b %errorlevel%
