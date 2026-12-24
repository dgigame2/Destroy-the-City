import json, glob
from PIL import Image
for i in range(1, 7): Image.open(f"atual/thumb{i}.png").convert("RGB").resize((768, 432), Image.LANCZOS).save(f"atual/t{i}.jpg", quality=92)
import os
novos = [("1 First bite", "bite", 1), ("2 Grow", "grow", 2), ("3 Clear the block", "clear", 5), ("4 Swallow", "swallow", 4), ("5 Clash", "clash", 3)]
arq = lambda n: f"final/{n}.jpg" if os.path.exists(f"final/{n}.jpg") else f"final/{n}_sem_texto.jpg"
G = {"be_a_tornado": "Tornado games", "chase_a_storm": "Tornado games", "tornado_ragdoll_sandbox": "Tornado games", "just_tornadoes": "Tornado games",
     "smash_a_city": "Destruction", "real_physics_destruction": "Destruction", "steal_an_egg": "Top of Home", "snipe_for_animals": "Top of Home", "throw_food_for_animals": "Top of Home"}
peers = [{"name": k.replace("_", " ").title(), "covers": sorted(p.replace("\\", "/") for p in glob.glob(f"refs/{k}_*.jpg")), "group": g} for k, g in G.items()]
json.dump({"game": "Disaster Evolution", "covers": [{"name": n, "file": arq(a), "control": f"atual/t{c}.jpg"} for n, a, c in novos], "peers": peers},
          open("brief.json", "w"), indent=1)
