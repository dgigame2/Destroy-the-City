import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
K = ["fidelidade","silhueta","proporcao","materiais","movimento","legibilidade","desempenho"]
# id: (nome, notas, resumo, problemas)
R = {
"O17": ("Crane",[9,9,9,8.5,9,8.5,9],"clarear amarelo + engrossar cabo/gancho",["Amarelo sai ocre/marrom: E8A21C -> ~F5B52A, escuro C9820F -> D9941A.","Cabo (0.063) some em tamanho de jogo: engrossar para 0.12; gancho e carga 1.3x.","Opcional: anel de giro na base mais claro."]),
"O18": ("CargoShip",[9,9,9,9,8.5,8.5,9],"hélice virou cruz dourada; casco some no escuro",["Propeller é um '+' dourado chapado (0.05) solto atrás da popa: 3 pás largas e grossas, grafite, sob o casco; hoje cruza o Hull (30 tris).","Casco azul-marinho funde no fundo escuro: clarear o azul e engrossar a faixa creme ou a borda do convés."]),
"O19": ("Buoy",[8.5,9,9,8.5,9,9,9],"falta a cintura do anel flutuador; cores apagadas",["Flutuador emenda no cone: fazer anel toroidal abaulado com estrangulamento antes do cone, como na prancha.","Coral sai tijolo: clarear para ~F0714F; lâmpada creme quente mais clara.","Opcional: rebites gastam tris (1460/1500)."]),
"O20": ("Submarine",[9,9.5,9.5,8.5,9,9,9],"amarelo lê como bronze/mostarda",["Clarear casco para amarelo vivo (~FFC928) e o tom escuro junto.","Periscópio sem lente escura na frente (prancha tem)."]),
"O21": ("CruiseShip",[8.5,9,9,9,9,8.5,9.5],"barras turquesa soltas no casco; branco cinzento",["Retângulos turquesa isolados no costado e perto da proa leem como erro: remover ou virar banda contínua no convés de popa.","Branco cinzento, baixo contraste em fundo claro: branco creme (~F7F2E6)."]),
"O22": ("Bus",[8,9,9,8.5,9,9,9],"teto plano (falta arco) e sem caixa de roda",["Teto arqueado da prancha virou caixa: arquear o teto (3 segmentos) e chanfrar cantos ~0.15.","Sem arco de roda: rodas atravessam a lateral (até 37 tris em repouso). Criar caixas/para-lamas.","Amarelo ocre: clarear (~FFC72E). Para-choque dianteiro solto 0.031."]),
"O23": ("Train",[9,9.5,9,9,9,9,9],"aprovado",["Opcional: cubo das rodas com 1 marca para o giro aparecer; chassi um tom mais claro. 1488/1500 tris: não acrescentar."]),
"O24": ("Skyscraper",[9,9.5,9.5,9,9,9,9.5],"aprovado",["Opcional: reflexo diagonal nas faixas de vidro."]),
"O25": ("Helicopter",[7,8.5,9,7,9,7.5,9.5],"fuselagem em xadrez azul/verde/cinza",["Frente da fuselagem pintada em quadrantes (azul/oliva/cinza), lê como bola de retalhos: casco todo oliva, barriga cinza, canopy azul-escuro em 2 vidros recortados com moldura oliva e janela lateral.","Oliva escuro: clarear um tom. Patins e braço de cauda 1.3x mais grossos."]),
"O26": ("Jet",[8,8.5,8,8.5,9,8,9.5],"fino demais; engrossar asas/fuselagem e clarear prata",["Asas e derivas parecem papel: espessura 2x, fuselagem ~1.3x mais alta (prancha é gordinha).","Canopy é bloco preto baixo: bolha elevada azul-escura; faltam entradas de ar laterais.","Cinza-azulado apagado: prata mais clara; faixas ciano mais largas."]),
"O27": ("Rocket",[8.5,9.5,9,9,9,9,9.5],"aletas viraram placas; a da frente lê como palito azul",["Aletas finas: 2.5x espessura, curvas; a frontal deve ser vermelha com detalhe azul (hoje só a borda azul aparece)."]),
"O28": ("Satellite",[9,9,9,9,9,9,9],"aprovado",["Opcional: painéis mais grossos (somem de topo); Dish encosta no Core ao girar (~10 tris)."]),
"O29": ("Meteor",[7,8,8.5,7.5,8.5,7.5,9],"cauda de placas cruzadas; 'parafusos' hexagonais",["Cauda é folhas planas cruzadas (explosão de papel): 3 gotas/cones volumétricos facetados (núcleo creme, laranja, borda translúcida).","Crateras viram porcas hexagonais salientes: afundar; rocha com cristas grandes irregulares, não icosfera.","Veios são fitas em ziguezague sobressaindo: fendas embutidas mais largas. Rocha castanho mais claro para fundo escuro."]),
"O30": ("MiniBlackHole",[7,8.5,9,7,8.5,8,8.5],"lê como planeta com anéis sólidos, não gás",["Disco são aros opacos duros (contra a regra de gás/energia): faixas mais largas, pontas afiladas, emissivas/Neon com transparência em camadas e halo de lente em volta do núcleo.","Core mostra facetas cinza (bola de discoteca): preto fosco sem especular, contorno lavanda.","DiskA x DiskB se cruzam em repouso (117 tris): risco de z-fighting. Girar os discos na normal inclinada, não em Z do mundo."]),
"O31": ("Cow",[8,8.5,8.5,9,9,9,9],"cabeça pequena/alta em caixa; orelhas-tábua; olhos colados",["Prancha: cabeça maior, mais baixa e à frente, arredondada, com pescoço.","Orelhas são placas brancas horizontais: folha curvada caída com miolo rosa.","Olhos saltados como óculos: embutir, com mancha preta em um. Cauda palito: engrossar."]),
"O32": ("Shark",[7.5,8.5,8,9,7,8.5,9.5],"boca/dentes soltos e fresta na cauda ao nadar",["Mandíbula é placa separada com vão vermelho enorme; fechada atravessa o Body (80 tris). Refazer boca: sorriso menor, mandíbula com volume encaixada no ventre.","10 ilhas soltas (dentes/detalhes a 0.02-0.08 do Body): encostar.","Tail1 abre fresta no Body a ±25°: sobrepor com calota na junta.","Cabeça mais redonda/larga; nadadeiras mais grossas."]),
"O33": ("BabyDragon",[8,9,8.5,9,8,8.5,9],"espinhos flutuando e asas descoladas do corpo",["2 espinhos dorsais flutuam (0.12 e 0.24).","WingL/WingR não tocam o Body (vão 0.055): estender a raiz para dentro.","Pernas dianteiras são canos colados e corpo é cone fino: barriga mais gorda, pernas curtas fundidas, cauda mais grossa.","Roxo escuro some no fundo escuro: clarear um tom. 1500/1500 tris: realocar, não somar."]),
}
p = ROOT + "/qa/objects.json"; d = json.load(open(p, encoding="utf-8"))
rows = []
for k, (n, v, s, pr) in R.items():
    ok = min(v) >= 9
    d[k] = [{"rodada": 1, "notas": dict(zip(K, v)), "problemas": pr, "aprovado": ok}]
    rows.append(f"| {k} {n} | R1 | " + " | ".join(str(x) for x in v) + f" | {'sim' if ok else 'não'} | {s} |")
json.dump(d, open(p, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
with open(ROOT + "/qa/LOG.md", "a", encoding="utf-8") as f:
    f.write("\n## Objects O17–O33, rodada 1 (versions/r1)\nPrimeira rodada: sem melhora a comparar. Testes: qa/qa_test2.py (rotação das peças, interseções, ilhas soltas, 96 px claro/escuro). Desempenho é estimativa (sem aparelho). Carga do guindaste (O17_Crane_Load) não testada em movimento.\n\n| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | problema/correção principal |\n|---|---|---|---|---|---|---|---|---|---|---|\n" + "\n".join(rows) + "\n")
print(len(d), [k for k,x in R.items() if min(x[1])>=9])
for k,x in R.items(): print(k, x[0], min(x[1]))
