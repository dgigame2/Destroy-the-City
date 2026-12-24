@echo off
rem Liga o Rojo para sincronizar o codigo com o Roblox Studio. No Studio: Plugins > Rojo > Connect (porta 34874).
cd /d "%~dp0"
echo Rojo ligado (Disaster Evolution). Deixe esta janela aberta enquanto trabalha no Studio.
rem o atalho do Rokit falha com "os error 3" em algumas maquinas: usa o rojo.exe direto quando existir
set "ROJO=%USERPROFILE%\.rokit\tool-storage\rojo-rbx\rojo\7.7.1\rojo.exe"
if not exist "%ROJO%" set "ROJO=rojo"
"%ROJO%" serve default.project.json
pause
