@echo off
setlocal
cd /d "%~dp0"
title Cove

rem The launcher writes cove-log.txt itself, so a closed window never hides the reason.
where bun >nul 2>nul
if not errorlevel 1 goto hasbun

rem Bun may have just been installed and not be on this window's PATH yet.
if exist "%USERPROFILE%\.bun\bin\bun.exe" goto usehome

echo.
echo   Bun is not installed yet. Run this once in PowerShell:
echo.
echo       powershell -c "irm bun.sh/install.ps1 ^| iex"
echo.
echo   Then close this window, reopen it, and double-click start.bat again.
echo.
pause
goto end

:usehome
set "BUN=%USERPROFILE%\.bun\bin\bun.exe"
goto depsok

:hasbun
set "BUN=bun"

:depsok
if exist "node_modules" goto buildok
echo.
echo   Installing dependencies. This only runs the first time and may take a minute...
echo.
call "%BUN%" install
if errorlevel 1 goto failed

:buildok
if exist "dist\index.html" goto run
echo.
echo   Building the app...
echo.
call "%BUN%" run build
if errorlevel 1 goto failed

:run
call "%BUN%" run launch
if errorlevel 1 goto failed
goto end

:failed
echo.
echo   Something went wrong. Details were saved to cove-log.txt:
echo       %~dp0cove-log.txt
echo.
echo   Copy the last few lines of that file into the chat and we'll fix it.
echo.
pause

:end
endlocal
