#!/bin/sh
# Build paralelo do chão único: 5 processos Blender (4 blocos da cidade + o resto), depois junta, exporta e faz prints.
cd "$(dirname "$0")"
B="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"
start=$(date +%s)
for g in "11:11" "12:12" "21:21" "22:22" "fora:00,01,02,03,10,13,20,23,30,31,32,33"; do
  tag=${g%%:*}; blocks=${g#*:}
  CHAO_PART=$tag CHAO_BLOCKS=$blocks "$B" --factory-startup --background --python build_chao_unico.py > "parts/log_$tag.txt" 2>&1 &
done
wait
echo "blocos em $(( $(date +%s) - start )) s"
"$B" --factory-startup --background --python merge_parts.py > parts/log_merge.txt 2>&1 && \
"$B" --factory-startup ChaoUnico.blend --background --python export_tudo.py >> parts/log_merge.txt 2>&1 && \
"$B" --factory-startup ChaoUnico.blend --background --python render_prev.py >> parts/log_merge.txt 2>&1 && \
python gen_inserir.py >> parts/log_merge.txt 2>&1
echo "EXIT $? total $(( $(date +%s) - start )) s"
grep -hE "Traceback|Error|after dissolve|merge OK|tudo OK|prints OK|inserir OK" parts/log_*.txt
