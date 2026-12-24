#!/bin/bash
# uso: rascunho.sh largura amostras cena...
B="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"; W=$1; A=$2; shift 2
i=0; for c in "$@"; do "$B" -b --factory-startup --python-exit-code 1 -P cenas.py -- $c rascunho/$c.png $W $A > rascunho/$c.log 2>&1 & i=$((i+1)); [ $((i%3)) = 0 ] && wait; done; wait
grep -h -A8 Traceback rascunho/*.log
python folha.py
