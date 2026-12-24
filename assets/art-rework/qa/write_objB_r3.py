import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = ["fidelidade","silhueta","proporcao","materiais","movimento","legibilidade","desempenho"]
R = {
"O25": ("Helicopter",[9,9,9,9,9,9,9.5],"aprovado: janela de porta grande e para-brisa envolvente",[]),
"O29": ("Meteor",[9,9,9,9,9,9,9],"aprovado: cauda em gota de 3 camadas, fendas ramificadas, crateras com borda",[]),
"O30": ("MiniBlackHole",[8,9,9,8.5,9,9,9],"discos grossos e em camadas, visíveis de perfil; bordas ainda duras",["Fitas continuam com borda dura, leem como aros; o branco-acinzentado parece porcelana: trocar por lavanda e esmaecer as bordas/pontas (transparência em degraus), com halo suave em volta do núcleo.","Materiais avaliados também pela prévia _neon.png, que é SIMULAÇÃO de Neon/transparência, não o motor: confirmar no Studio."]),
"O31": ("Cow",[8.5,9,8.5,9,9,9,9],"cabeça maior, baixa e à frente; orelhas agora grandes demais",["Orelhas viraram pás longas (de cima parecem antenas, em 3/4 cobrem o pescoço): ~60% do comprimento, mais largas na base e caídas para o lado.","Opcional: cauda menos palito."]),
"O32": ("Shark",[9,9,9,9,9,9,9],"aprovado: dentes legíveis de frente, boca com volume",["Opcional: degrau pequeno na junta da cauda a ±25°."]),
"O33": ("BabyDragon",[9,9,9,9,9,9,9],"aprovado: barriga gorda e pernas curtas fundidas",["1500/1500 tris: não acrescentar."]),
}
p = ROOT + "/qa/objects.json"; d = json.load(open(p, encoding="utf-8"))
r2other = sorted(k for k in d if int(k[1:]) <= 16 and any(e["rodada"]==2 for e in d[k]))
print("O01-O16 r2 entries:", len(r2other), r2other)
rows = []
for k,(n,v,s,pr) in R.items():
    prev = min([e for e in d[k] if e["rodada"]==2][0]["notas"].values()); ok = min(v) >= 9
    d[k] = [e for e in d[k] if e["rodada"] != 3] + [{"rodada":3,"notas":dict(zip(K,v)),"problemas":pr,"aprovado":ok}]
    rows.append(f"| {k} {n} | R3 | " + " | ".join(map(str,v)) + f" | {'sim' if ok else 'não'} | {prev} -> {min(v)}; {s} |")
json.dump(d, open(p,"w",encoding="utf-8"), indent=1, ensure_ascii=False)
open(ROOT+"/qa/LOG.md","a",encoding="utf-8").write("\n## Objects O17–O33, rodada 3 (versions/r3)\nSó O25, O29–O33. Testes: qa/qa_objB_r2.py, renders em qa/renders/objB_r3/. O30: O30_MiniBlackHole_neon.png é simulação de Neon/transparência.\n\n| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R2 -> R3; o que mudou/falta |\n|---|---|---|---|---|---|---|---|---|---|---|\n" + "\n".join(rows) + "\n")
last = {k: max(v, key=lambda e: e["rodada"]) for k,v in d.items()}
print("total", len(d), "not approved overall:", sorted(k for k,e in last.items() if not e["aprovado"]))
