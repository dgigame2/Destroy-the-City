import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = ["fidelidade","silhueta","proporcao","materiais","movimento","legibilidade","desempenho"]
R = {
"O17": ("Crane",[9,9,9,9,9,9,9],"aprovado: amarelo, cabo e gancho corrigidos",[]),
"O18": ("CargoShip",[9,9,9,9,9,9,9],"aprovado: hélice de 3 pás grafite e casco azul mais claro",[]),
"O19": ("Buoy",[9,9,9,9,9,9,9],"aprovado: anel separado do cone e coral vivo",["Opcional: anel mais arredondado. 1484/1500 tris."]),
"O20": ("Submarine",[9,9.5,9.5,9,9,9,9],"aprovado: amarelo vivo e lente no periscópio",[]),
"O21": ("CruiseShip",[9,9,9,9,9,9,9.5],"aprovado: barras soltas saíram, branco creme",[]),
"O22": ("Bus",[9,9,9,9,9,9,9],"aprovado: teto arqueado, arcos de roda, para-choque preso",["Opcional: em 3/4 baixo as rodas do outro lado aparecem sob o casco."]),
"O25": ("Helicopter",[8.5,9,9,9,9,9,9.5],"xadrez resolvido; janelas pequenas",["Janela lateral é um quadradinho tipo adesivo e o para-brisa é curto: janela da porta grande e trapezoidal; canopy envolvendo mais o nariz, como na prancha."]),
"O26": ("Jet",[9,9,9,9,9,9,9.5],"aprovado: bolha, entradas de ar, prata clara",["Opcional: asas um pouco mais grossas."]),
"O27": ("Rocket",[9,9.5,9,9,9,9.5,9.5],"aprovado: aletas grossas, frontal vermelha",[]),
"O29": ("Meteor",[8,8.5,9,8.5,9,9,9],"cauda volumétrica, mas lê como espinhos; fenda única",["Cauda: cones separados parecem cristais; unir em 3 gotas envolventes (núcleo creme, laranja, borda).","Uma faixa laranja equatorial deixa a rocha como 'partida ao meio': 3-4 fendas ramificadas. Crateras leem como faces faltando: dar borda em anel."]),
"O30": ("MiniBlackHole",[7.5,8.5,9,8.5,9,8.5,9],"núcleo preto e discos sem cruzar; ainda lê como planeta com anéis",["Disco segue com fitas duras e finas, some de perfil: camadas largas com pontas afiladas, volume/espessura de gás, halo de lente claro em volta do núcleo e transparência/Neon (se só no motor, entregar prévia que mostre)."]),
"O31": ("Cow",[8.5,9,8.5,9,9,9,9],"orelhas e olhos melhores; cabeça ainda pequena e alta",["Cabeça 1.25x, mais baixa e à frente, com pescoço.","Orelha de perfil lê como risco rosa: mais larga e horizontal-caída. Cauda ainda palito."]),
"O32": ("Shark",[8.5,9,9,9,8.5,9,9],"dentes presos; mandíbula e junta da cauda ainda marcam",["Mandíbula é faixa fina com corte vertical visível atrás: mais volume, sorriso branco maior com dentes legíveis de frente.","Junta Tail1 ainda mostra degrau a ±25°: calota arredondada sobreposta."]),
"O33": ("BabyDragon",[8.5,9,8.5,9,9,9,9],"espinhos e asas presos, roxo claro; corpo ainda cone e pernas-cano",["Barriga/quadril mais gordos; pernas dianteiras curtas e fundidas ao peito (hoje dois canos).","1500/1500 tris: realocar."]),
}
p = ROOT + "/qa/objects.json"; d = json.load(open(p, encoding="utf-8"))
rows = []
for k,(n,v,s,pr) in R.items():
    r1 = d[k][0]["notas"]; ok = min(v) >= 9
    d[k] = [e for e in d[k] if e["rodada"] != 2] + [{"rodada":2,"notas":dict(zip(K,v)),"problemas":pr,"aprovado":ok}]
    rows.append(f"| {k} {n} | R2 | " + " | ".join(map(str,v)) + f" | {'sim' if ok else 'não'} | {min(r1.values())} -> {min(v)}; {s} |")
json.dump(d, open(p,"w",encoding="utf-8"), indent=1, ensure_ascii=False)
open(ROOT+"/qa/LOG.md","a",encoding="utf-8").write("\n## Objects O17–O33, rodada 2 (versions/r2)\nSó os corrigidos (O23, O24, O28 já aprovados). Cor julgada pelo hex/paleta. Testes: qa/qa_objB_r2.py, renders em qa/renders/objB_r2/.\n\n| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R1 -> R2; o que mudou/falta |\n|---|---|---|---|---|---|---|---|---|---|---|\n" + "\n".join(rows) + "\n")
ap=[k for k,x in R.items() if min(x[1])>=9]; print(len(ap), ap, len(d))
