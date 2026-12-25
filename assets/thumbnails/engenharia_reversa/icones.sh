#!/bin/bash
# bash icones.sh torre boca -> icone/base/<nome>.png e _mask.png
for c in "$@"; do n=${c/engole/mordida}; "/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python-exit-code 1 -P cenas_ref.py -- icone_$n icone/base/$c.png 1024 20 > rascunho/icone_$c.log 2>&1 || tail -5 rascunho/icone_$c.log; done
