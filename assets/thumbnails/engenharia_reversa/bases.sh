#!/bin/bash
# bash bases.sh torre caminho -> base/<nome>.png e _mask.png em alta
for c in "$@"; do "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python-exit-code 1 -P cenas_ref.py -- $c base/$c.png 1920 20 > rascunho/$c.log 2>&1 || tail -5 rascunho/$c.log; done
