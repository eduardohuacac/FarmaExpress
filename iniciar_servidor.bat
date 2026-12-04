@echo off
REM Arranca el servidor de recetas de FarmaExpress
cd /d "%~dp0"
if not exist venv (
  echo Primero ejecuta instalar.bat
  pause
  exit /b 1
)
if not exist .env copy .env.example .env
call venv\Scripts\activate
echo.
echo Direcciones IP de esta PC (usa la del Wi-Fi en la app):
ipconfig | findstr /i "IPv4"
echo.
python wsgi.py
pause
