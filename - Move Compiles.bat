@echo off
setlocal

set SCRIPT=%~dp0scripts\Deploy-Compiles.ps1
set ROOT=%~dp0.

if not exist "%SCRIPT%" (
	echo [error] Script nao encontrado: %SCRIPT%
	exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Root "%ROOT%"
if errorlevel 1 (
	echo [error] Falha ao mover/copiar binarios.
	exit /b 1
)

echo [ok] Deploy de binarios concluido.
exit /b 0