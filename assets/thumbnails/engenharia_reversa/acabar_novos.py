"""base -> cenarios_novos/<n>.png com brilho, luz de borda e contorno (tornado e prédio quebrado ficam sem linha: ela treme neles)."""
import sys
from acabamento import acabar
SEM = {"centro": (0, 1, 2)}  # tornado, base e topo do prédio
for n in sys.argv[1:]: acabar(n + "_base", "cenarios_novos", 4, 6, SEM.get(n, (0,))).save(f"cenarios_novos/{n}.png")
