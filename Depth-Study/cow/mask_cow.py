from PIL import Image,ImageDraw
import sys
from pathlib import Path
import numpy as np
p=Path(sys.argv[1]);src=Image.open(p.parent/'source'/'ref3.png').convert('RGB')
# Traced subject in the original 284x235 pixel frame. Excludes contact shadow.
outline=[(0,106),(3,91),(9,85),(9,71),(29,56),(30,43),(37,35),(58,22),(89,12),(100,11),(150,26),(162,30),(167,21),(176,18),(183,22),(192,34),(205,30),(214,10),(217,6),(225,5),(230,10),(234,17),(238,29),(253,30),(268,35),(270,41),(266,55),(260,61),(267,73),(269,85),(277,92),(283,102),(283,117),(279,131),(276,135),(227,153),(215,155),(215,195),(211,202),(193,209),(182,207),(170,202),(165,182),(155,184),(158,218),(154,224),(140,230),(119,222),(113,218),(114,188),(105,188),(90,182),(88,176),(88,153),(83,155),(85,191),(83,199),(65,205),(39,197),(39,146),(31,140),(30,114),(23,116),(11,117)]
mask=Image.new('L',src.size);ImageDraw.Draw(mask).polygon(outline,fill=255)
# Restore background holes between the hoof columns, where visible.
D=ImageDraw.Draw(mask)
D.polygon([(86,152),(88,153),(88,177),(92,181),(88,187),(86,183)],fill=0)
D.polygon([(157,163),(168,158),(170,186),(169,194),(161,190)],fill=0)
mask.save(p/'reference-mask.png')
tmp=src.convert('RGBA');tmp.putalpha(mask);tmp.save(p/'reference-cutout.png')
src.resize((852,705)).save(p/'inspect-source.png')

