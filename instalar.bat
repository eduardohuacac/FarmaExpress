@echo off
REM Instala el servidor de recetas de FarmaExpress (solo la primera vez)
cd /d "%~dp0"
echo Creando entorno virtual...
python -m venv venv || goto :error
call venv\Scripts\activate
python -m pip install --upgrade pip
echo Instalando dependencias (puede tardar varios minutos)...
pip install -r requirements.txt || goto :error
if not exist .env copy .env.example .env
echo.
echo Instalacion completa. Ahora ejecuta iniciar_servidor.bat
pause
exit /b 0
:error
echo Ocurrio un error durante la instalacion.
pause
exit /b 1
