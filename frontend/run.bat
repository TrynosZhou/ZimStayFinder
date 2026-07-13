@echo off
set FLUTTER=C:\flutter\bin\flutter.bat
if not exist "%FLUTTER%" (
  echo Flutter not found at C:\flutter
  echo Install from https://docs.flutter.dev/get-started/install/windows
  exit /b 1
)
cd /d "%~dp0"
if "%1"=="" (
  "%FLUTTER%" run -d emulator-5554
) else (
  "%FLUTTER%" run -d %1
)
