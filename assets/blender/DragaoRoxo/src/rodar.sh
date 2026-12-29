# uso: bash rodar.sh v02 "frente,esq dir,tresq"  (cada grupo roda em paralelo)
mkdir -p ../renders/$1
for g in ${2:-frente,esq dir,tresq}; do
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python-exit-code 1 --python montar.py -- "$PWD/../renders/$1/modelo_${g//,/_}.blend" "$PWD/../renders/$1" $g 2>&1 | grep -E "Error|Traceback|File " | head &
done; wait
$PY comparar.py .. ../renders/$1 ${3:-frente,esq,dir,tresq}
