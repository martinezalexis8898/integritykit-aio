@echo off
setlocal
if "%~1"=="" goto :usage
if "%~2"=="" goto :usage
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Release-All.ps1" -Version "%~1" -VersionCode %~2 %3 %4 %5 %6
exit /b %ERRORLEVEL%

:usage
echo Usage: release.cmd ^<Version^> ^<VersionCode^> [extra args]
echo Example: release.cmd v1.7.4 174
exit /b 1
