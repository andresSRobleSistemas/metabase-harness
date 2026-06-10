@echo off
set "BASEDIR=%~dp0"
if "%BASEDIR:~-1%"=="\" set "BASEDIR=%BASEDIR:~0,-1%"

echo =======================================
echo  PRE-VUELO
echo =======================================
echo.
powershell -ExecutionPolicy Bypass -File "%BASEDIR%\bootstrap.ps1" -ConfigFile "%BASEDIR%\client-config.json" -ScriptsPath "%BASEDIR%" -DryRun
if %ERRORLEVEL% neq 0 (
    echo.
    echo PRE-VUELO FAIL: copiar los binarios indicados arriba y volver a ejecutar.
    pause
    exit /b 1
)
echo.
echo =======================================
echo  PRE-VUELO OK - iniciando bootstrap
echo =======================================
echo.
powershell -ExecutionPolicy Bypass -File "%BASEDIR%\bootstrap.ps1" -ConfigFile "%BASEDIR%\client-config.json" -ScriptsPath "%BASEDIR%"
pause
