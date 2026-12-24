import sys; sys.path.insert(0,__file__.rsplit("catalogo.py",1)[0] or ".")
from kit import *
reset(); ceu("#8899aa","#8899aa"); sol((50,10,30))
cubo("g",(0,0,-1),(900,900,2),mat("g","#55aa55"))
for i,n in enumerate("breeze dust tornado super hurricane fire void magma".split()):
    por(n,(-84+i*24,30,0),20); print(n,lib(n)[1])
for i,n in enumerate("House GableHouse BigHouse Cottage Bungalow Townhouse Bakery CornerStore FlowerShop Mansion GlassTower Skyscraper".split()):
    por(n,(-88+i*16,0,0),11 if i<10 else 16); print(n,lib(n)[1])
camera((0,-150,45),(0,8,8),30); render(AQUI/"rascunho/catalogo.png",1920,16)
