"""Capas 16:9 públicas dos jogos do topo -> refs/topo/ (arte de outros jogos: só estudo, não publicar)."""
import json, os, re, time, urllib.request as u, uuid
from concurrent.futures import ThreadPoolExecutor
def j(url): return json.load(u.urlopen(u.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=20))
os.makedirs("refs/topo", exist_ok=True); s = uuid.uuid4(); jogos = {}
d = j(f"https://apis.roblox.com/explore-api/v1/get-sorts?sessionId={s}&device=computer&country=all")
for k in d.get("sorts", []):
    for g in k.get("games", [])[:25]: jogos.setdefault(g["universeId"], (g.get("playerCount", 0), g["name"], k.get("sortId")))
top = sorted(jogos.items(), key=lambda x: -x[1][0])[:48]; print(len(jogos), "jogos")
ids = ",".join(str(i) for i, _ in top)
t = j(f"https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds={ids}&countPerUniverse=1&defaults=true&size=768x432&format=Png&isCircular=false")
url = {x["universeId"]: x["thumbnails"][0]["imageUrl"] for x in t["data"] if x.get("thumbnails") and x["thumbnails"][0].get("imageUrl")}
def baixa(a):
    n, (i, (p, nome, _)) = a
    if i in url: open(f"refs/topo/{n:02d}.png", "wb").write(u.urlopen(url[i], timeout=20).read()); return f"{n:02d} {p} {re.sub(r'[^ -~]', '', nome)[:44]}"
with ThreadPoolExecutor(8) as e: r = [x for x in e.map(baixa, enumerate(top)) if x]
open("refs/topo/lista.txt", "w", encoding="utf8").write("\n".join(r)); print("\n".join(r))
