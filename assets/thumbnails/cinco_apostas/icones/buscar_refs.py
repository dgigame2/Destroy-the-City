"""Baixa ícones públicos dos jogos de referência. Só envia o nome público do jogo de referência."""
import json, re, urllib.request, urllib.parse, uuid
from concurrent.futures import ThreadPoolExecutor
N = ["Be a Tornado", "Chase a Storm", "Tornado Ragdoll Sandbox", "Just Tornadoes", "Smash a City", "Real Physics Destruction", "Steal An Egg", "Snipe For Animals", "Throw Food For Animals"]
g = lambda u: urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0"}), timeout=15).read()
lim = lambda s: re.sub(r"[^a-z0-9]+", " ", re.sub(r"\[.*?\]", "", s.lower())).strip()
def um(n):
    try:
        d = json.loads(g("https://apis.roblox.com/search-api/omni-search?" + urllib.parse.urlencode(dict(searchQuery=n, pageType="all", sessionId=str(uuid.uuid4())))))
        c = [x for r in d["searchResults"] if r.get("contentGroupType") == "Game" for x in r["contents"]]
        ok = [x for x in c if lim(n) in lim(x["name"])]
        if not ok: return n, "sem nome igual", [x["name"] for x in c[:3]]
        x = max(ok, key=lambda x: x.get("playerCount", 0))
        t = json.loads(g(f"https://thumbnails.roblox.com/v1/games/icons?universeIds={x['universeId']}&size=256x256&format=Png&isCircular=false"))["data"][0]
        open("icones/refs/" + n.lower().replace(" ", "_") + ".png", "wb").write(g(t["imageUrl"]))
        return n, x["name"], x["universeId"], x.get("playerCount")
    except Exception as e: return n, "ERRO", repr(e)[:150]
with ThreadPoolExecutor(3) as ex:
    for r in ex.map(um, N): print(ascii(r))
