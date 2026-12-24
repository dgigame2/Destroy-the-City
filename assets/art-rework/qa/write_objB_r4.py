import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = ["fidelidade","silhueta","proporcao","materiais","movimento","legibilidade","desempenho"]
R = {
"O30": ("MiniBlackHole",[9,9,9,9,9,8.5,8.5],"agora lê como gás em espiral; lava no fundo claro e tem muitas camadas transparentes",["Fundo claro: braços lavanda quase somem em 96 px; escurecer/saturar a camada externa (roxo médio) sem mexer no miolo.","Desempenho (estimativa): 9 malhas com alfa < 1 sobrepostas e concêntricas, x3 equipamentos = 27; risco de overdraw e de ordenação no Roblox. Reduzir para <= 4 (1 halo, 2 camadas de disco) ou fazer versão Low para celular fraco.","Nota de materiais baseada em render EEVEE que SIMULA o motor: confirmar no Studio."]),
"O31": ("Cow",[9,9,9,9,9,9,9],"aprovado: orelhas menores e caídas",["Opcional: olhos ainda saltam um pouco do perfil; cauda menos palito."]),
}
p = ROOT + "/qa/objects.json"; d = json.load(open(p, encoding="utf-8"))
rows = []
for k,(n,v,s,pr) in R.items():
    prev = min([e for e in d[k] if e["rodada"]==3][0]["notas"].values()); ok = min(v) >= 9
    d[k] = [e for e in d[k] if e["rodada"] != 4] + [{"rodada":4,"notas":dict(zip(K,v)),"problemas":pr,"aprovado":ok}]
    rows.append(f"| {k} {n} | R4 | " + " | ".join(map(str,v)) + f" | {'sim' if ok else 'não'} | {prev} -> {min(v)}; {s} |")
json.dump(d, open(p,"w",encoding="utf-8"), indent=1, ensure_ascii=False)
open(ROOT+"/qa/LOG.md","a",encoding="utf-8").write("\n## Objects, rodada 4 (versions/r4): O30, O31\nO30 julgado pelo render EEVEE com transparência (objects/b_neon.py), que simula o motor; claro/escuro em 96 px: qa/qa_o30_light.py.\n\n| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R3 -> R4; o que mudou/falta |\n|---|---|---|---|---|---|---|---|---|---|---|\n" + "\n".join(rows) + "\n")
print("ok")
