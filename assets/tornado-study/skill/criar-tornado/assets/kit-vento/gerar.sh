#!/bin/bash
# Gera tudo a partir de conceito.json: malhas (Blender), cores, vento e o place de teste. Rodar no Git Bash, na pasta do tornado.
# bash gerar.sh          -> tudo
# bash gerar.sh cores    -> só cores, vento e place (rápido; serve quando só mudaram cores, poeira, balanço ou o Luau)
set -e
cd "$(dirname "$0")"
B="${BLENDER:-$(ls -d "/c/Program Files/Blender Foundation/"*/blender.exe 2>/dev/null | sort -V | tail -1)}"
python src/corpo.py & c=$!
python src/vento.py & v=$!
if [ "$1" != cores ]; then
	[ -x "$B" ] || { echo "Blender não achado: defina BLENDER"; exit 1; }
	"$B" -b --factory-startup -P src/exportar.py 2>&1 | grep -E "RESULT|Error|File \"" || true
fi
wait $c; wait $v
for f in Dados Corpo Vento; do [ -s roblox/src/$f.json ] || { echo "faltou $f.json"; exit 1; }; done
cd roblox && rojo build -o Tornado.rbxl
