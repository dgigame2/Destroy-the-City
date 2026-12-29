# uso: bash sopro.sh r1  -> renderiza os 28 quadros de lado em 4 processos e monta a folha
B="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"; T=C:/Users/Win11-User/AppData/Local/Temp/claude/s/089600685956/scratchpad/rt; O="$PWD/../fogo/$1"; mkdir -p "$O"
for g in 46,47,48,49,50,51,52 53,54,55,56,57,58,59 60,61,62,63,64,65,66 67,68,69,70,71,72,73; do ( FOGO="$O" QUADROS=$g "$B" -b --factory-startup --python-exit-code 1 --python rig.py -- $T $T/p 2>&1 | grep -E "Error:|Traceback|File \"C" ) & done; wait
$PY folha_fogo.py $1
