@echo off
setlocal
cd /d "%~dp0flutter_app"
call flutter pub get
if errorlevel 1 exit /b 1
call flutter build web --web-renderer html --release --pwa-strategy none
if errorlevel 1 exit /b 1
cd /d "%~dp0"
python serve.py
