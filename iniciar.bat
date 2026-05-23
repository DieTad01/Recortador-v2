@echo off
echo Activando entorno virtual...
call venv\Scripts\activate

echo Iniciando Catalog Cropper...
echo Abre tu navegador en: http://localhost:8000
echo Presiona CTRL+C para detener el servidor
echo.

uvicorn app.main:app --host 0.0.0.0 --port 8000
pause