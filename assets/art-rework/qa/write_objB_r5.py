import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = ["fidelidade","silhueta","proporcao","materiais","movimento","legibilidade","desempenho"]
v = [9,9,9,9,9,9,9]
p = ROOT + "/qa/objects.json"; d = json.load(open(p, encoding="utf-8"))
pr = ["Opcional: camada externa opaca deixa a borda um pouco dura; alfa ~0.9 se o Studio permitir sem perder o fundo claro.","Render EEVEE SIMULA o motor e desempenho é estimativa: conferir Neon, ordenação das 3 peças transparentes e celular fraco no Studio."]
d["O30"] = [e for e in d["O30"] if e["rodada"] != 5] + [{"rodada":5,"notas":dict(zip(K,v)),"problemas":pr,"aprovado":True}]
json.dump(d, open(p,"w",encoding="utf-8"), indent=1, ensure_ascii=False)
open(ROOT+"/qa/LOG.md","a",encoding="utf-8").write("\n## Objects, rodada 5 (versions/r5): O30\n1164 tris, 7 peças, 3 transparentes. Julgado pelo render EEVEE (simulação do motor) e claro/escuro 96 px.\n\n| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R4 -> R5; o que mudou/falta |\n|---|---|---|---|---|---|---|---|---|---|---|\n| O30 MiniBlackHole | R5 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; borda externa roxa lê no fundo claro, 9 -> 3 peças transparentes |\n")
print("ok")
