@echo off
setlocal
cd /d "%~dp0"
set SKIN_DIR=%APPDATA%\Rainmeter\Skins\Bomboclat
set SKIN_DIR2=%USERPROFILE%\OneDrive\Documents\Rainmeter\Skins\Bomboclat
if not exist "%SKIN_DIR%" mkdir "%SKIN_DIR%"
if not exist "%SKIN_DIR2%" mkdir "%SKIN_DIR2%"
copy /Y "Bomboclat\Bomboclat.ini" "%SKIN_DIR%\Bomboclat.ini" >nul
copy /Y "Bomboclat\Bomboclat.ini" "%SKIN_DIR2%\Bomboclat.ini" >nul
if errorlevel 1 (
  echo FAILED to copy. Is Rainmeter at "%ProgramFiles%\Rainmeter\Rainmeter.exe"?
  pause
  exit /b 1
)
echo Installed to %SKIN_DIR%
echo Loading skin in Rainmeter...
"%ProgramFiles%\Rainmeter\Rainmeter.exe" "!RefreshApp"
timeout /t 2 >nul
"%ProgramFiles%\Rainmeter\Rainmeter.exe" "!ActivateConfig" Bomboclat Bomboclat.ini
echo.
echo Done. Drag the widget anywhere on your desktop.
echo Double-click it to toggle click-through (clicks pass through to the desktop).
echo It only shows live data while the native stack runs: in Ubuntu  ./run.sh
pause
