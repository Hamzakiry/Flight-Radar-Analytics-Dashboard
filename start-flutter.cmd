@echo off
cd /d "%~dp0flutter_app"
call flutter pub get
if errorlevel 1 exit /b 1
call flutter run -d chrome --web-port 8767 --web-renderer html
