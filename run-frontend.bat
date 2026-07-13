@echo off
cd /d "%~dp0frontend"
set FLUTTER=C:\flutter\bin\flutter.bat
if not exist "%FLUTTER%" (
  echo Flutter not found at C:\flutter
  exit /b 1
)
if "%1"=="" (
  "%FLUTTER%" run -d emulator-5554
) else (
  "%FLUTTER%" run -d %1
)
