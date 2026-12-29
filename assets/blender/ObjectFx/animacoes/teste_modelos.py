import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
city((0, -70, 40), (0, 0, 8), False)
M = os.path.join(ART, "review-r2", "roblox-models")
L = [lambda: orbital("Excavator", 9), lambda: orbital("ATM", 9), lambda: orbital("BankVault", 9), lambda: gltf(BL + "/Crane.glb", 9, -90), lambda: ship(9, 0), lambda: orbital("Submarine", 9), lambda: gltf(M + "/DE_Train_Art.glb", 9), lambda: gltf(BL + "/Skyscraper.glb", 9), lambda: orbital("Helicopter", 9), lambda: orbital("Jet", 9), lambda: orbital("Rocket", 9), lambda: orbital("Satellite", 9), lambda: gltf(M + "/DE_Meteor_Art.glb", 9), lambda: gltf(BL + "/MiniBlackHole.glb", 9), lambda: gltf(BL + "/Cow.glb", 9), lambda: gltf(BL + "/Shark.glb", 9), lambda: gltf(BL + "/BabyDragon.glb", 9)]
for i, f in enumerate(L):
    r, p = f(); r.location = (-32 + (i % 6) * 13, 12 - (i // 6) * 13, 5); print("OBJ", i, [(o.name, tuple(round(v, 1) for v in o.dimensions)) for o in r.children][:8], flush=True)
finish("teste", 1, [0])
