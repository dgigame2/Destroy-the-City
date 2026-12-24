import json, os
K="fidelidade silhueta proporcao materiais movimento legibilidade desempenho".split()
D={
"O01":("Car",[7,7.5,7.5,9,9,8.5,9],[
"Lê como jipe/SUV quadrado, não hatch arredondado. Body: trocar cabine-caixa por perfil lateral extrudado (teto curvo em 3 segmentos, traseira inclinada ~10°), capô trapezoidal caindo ~12° para a frente, chanfro 0.15 no teto; remover a 'tampa' saliente do teto.",
"Rodas saem para fora sem caixa de roda. Adicionar para-lamas em arco (#C8432F, espessura 0.12) nas 4 rodas e recolher as rodas 0.12 em X (pivô x=±0.98).",
"Faróis parecem pedras; fazer cápsulas horizontais 0.45x0.22 #FFF2B8 com grade central #33333B. Faltam sulco de porta e maçaneta (ripa 0.04 #B5262B).",
"Cor sai mais fechada que a prancha: corpo #EF5B45 -> #F76A52."],"perfil arredondado de hatch + para-lamas"),
"O02":("Cone",[9,9.5,9.5,9,8.5,9,9.5],[
"Faixas brancas estão fundidas em Body; o doc pede regiões controláveis para o piscar do XP. Separar em peça 'Bands' (pivô no centro do cone).",
"Opcional: ressalto de borracha na junção cone/base (anel r=0.95, h=0.12, #2B2A30) e cantos da base mais arredondados."],"separar faixas em peça 'Bands'"),
"O03":("Mailbox",[9,9,9,9,9,8.5,9.5],[
"Bandeira fina some em 96 px: aumentar o pano para 0.55x0.38 (hoje ~0.4x0.2) e haste 0.12 de largura.",
"Poste #23242B some em fundo escuro: usar #4A4756.",
"Animador: repouso deve ser bandeira baixada (girar em X para trás, +Y, para não cruzar a porta); porta abre com Z negativo (Z positivo entra no corpo)."],"bandeira maior e poste mais claro"),
"O04":("Barrel",[9,9,9.5,9,9,9,9],[
"Sem bloqueio. Stripe está 0.025 afastada do corpo (não visível no jogo)."],"aprovado"),
"O05":("Hydrant",[9,9.5,9.5,9,9,9,9],[
"Sem bloqueio. Opcional: 6 gomos no domo como na prancha."],"aprovado"),
"O06":("Truck",[8,8.5,9,9,9,8.5,9],[
"Faltam para-lamas: rodas parecem soltas do chassi. Adicionar arcos grafite #4A4D57 (espessura 0.14, largura 0.55) sobre as 4 rodas.",
"Capô curto e chapado: alongar 0.25 em -Y e chanfrar o topo; grade escura #33333B 0.9x0.35 entre os faróis; faróis de 0.18 para 0.3 com moldura #C9CFD6.",
"Verde sai escuro, painéis da caçamba quase não leem: #6F9A45 -> #7FAE52, nervuras #4C6E31 salientes 0.06."],"para-lamas + frente com capô/grade/faróis"),
"O07":("IceCreamStand",[7,7.5,9,9,8.5,8,9],[
"Casquinha está de ponta para cima (lê como chapéu/cone de trânsito). Prancha: casquinha com a BOCA aberta para cima, inclinada ~35°, ponta enterrada no prato. Inverter a peça Cone, adicionar anel da borda (raio 0.55, #E7A84E) e miolo #B9742C.",
"Canopy a 6° em X atravessa a Window: limitar o balanço a ±3° ou subir Canopy 0.08 em Z.",
"Rosa/creme apagados: #F28DAE -> #FF9DBC, #F8E6C4 -> #FFF0D2."],"inverter casquinha (boca para cima, 35°)"),
"O08":("FoodCart",[8.5,9,9,9,8.5,9,9],[
"Falta a vitrine (doc: vitrine com comida + região de brilho da cura). Adicionar peça 'Window' baixa no balcão frontal: moldura #D8D5CC e vidro #AEE3EC 1.6x0.35, na frente da comida.",
"Colunas finas demais para o jogo: raio >= 0.07.",
"Balanço do toldo seguro até ±5°."],"adicionar vitrine 'Window'"),
"O09":("Plane",[7,7.5,8,9,9,7.5,9],[
"Asas são duas ripas finas. Refazer asa em prisma: corda 1.0 na raiz e 0.65 na ponta, espessura 0.16, enflechamento ~15°, raiz a meia altura; branca com faixa coral larga na ponta, em vez de listras repetidas.",
"Estabilizadores traseiros 40% maiores; cauda da fuselagem deve afinar mais (raio final ~0.25) e subir.",
"Falta bocal traseiro (anel #8F97A3 r=0.22 + centro #33333B). Canopy precisa de moldura coral #EF604A contínua."],"asas largas enflechadas"),
"O10":("OilTank",[8.5,9,9,9,8,8,9],[
"Faixa âmbar não é peça separada; o doc pede material controlável para o pulso. Criar peça 'Stripe'.",
"Some em fundo escuro: corpo #4E5662 -> #66707F, pés #3A3F49 -> #596270, aros #8A929E -> #A9B2BF.",
"Pés são duas pernas finas; prancha tem berço: sapatas largas (1.0 x 0.55 x 0.2) unidas por sela sob o tanque. Tampas laterais mais abauladas (mais um anel)."],"peça Stripe + clarear + berço robusto"),
"O11":("Excavator",[7.5,8,7,9,8.5,7,9],[
"Estreita e fina (largura 1.73 para comprimento 4): escalar X em 1.3 (esteiras em x=±0.8, largura 0.6), carroceria mais larga; lança e braço com seção +60% (≈0.42x0.34); caçamba 25% maior. Encurtar o alcance da lança ~15% para a máquina ocupar mais do envelope.",
"Cabine pequena: +25% em largura/altura, vidro #3E6488 com moldura #23242B.",
"Amarelo apagado: #C9861C -> #E59A1F, #F2B02A -> #FFC22E.",
"Pistão é parte fixa do Boom: em Boom -25° a haste fica solta no ar. Separar cilindro (preso à carroceria) e haste, ou encurtar e prender dentro da lança. Dentes #F4F2EC maiores (0.16x0.3)."],"engrossar braço e alargar a máquina (X 1.3)"),
"O12":("CoolingTower",[9,9.5,9.5,9,9,9,9],[
"Sem bloqueio. Accent superior 0.031 fora da casca (não visível). Opcional: juntar Base/Ladder/Pipe/Rim em uma peça."],"aprovado"),
"O13":("ATM",[9,9,9.5,9,9,9,9],[
"Sem bloqueio. Opcional: tela #3BE3D6 como região emissiva no Roblox."],"aprovado"),
"O14":("ArmoredTruck",[8,8.5,9,8.5,9,7.5,8.5],[
"Muito escuro; vidros, rodas e chassi se fundem (pior em fundo escuro): carroceria #67788C -> #7F92AA, teto #8595A8 -> #A3B3C7, calotas #B9C2CE.",
"Faróis quase invisíveis: 0.28 #FFF2B8 com moldura #C9CFD6; grade com moldura clara, como na prancha.",
"Faltam para-lamas salientes (#4A586B, 0.14) sobre as 4 rodas.",
"12 peças: juntar Chassis/Grille/Bumper/Stripe/Fender em Body (menos draw calls)."],"clarear paleta + faróis e para-lamas"),
"O15":("BankVault",[9,9,9,8.5,8.5,8.5,9],[
"Ouro sai cáqui: #A89345 -> #C9A445, #7C6B2E -> #94782C; moldura azul-cinza #5F7488 -> #718AA3 para separar do grafite.",
"Porta a +60° cruza o Frame (18->46 pares): mover pivô de Door para x=1.36, y=-1.50.",
"Laterais/traseira lisas: 4-6 rebites grandes (cubo 0.14, #8F97A3) por face ou uma cinta vertical."],"ouro mais vivo + pivô da porta"),
"O16":("Container",[9,9,9.5,9,9,9,9],[
"Sem bloqueio. Opcional: 3 nervuras horizontais nas portas como na prancha."],"aprovado"),
}
js={};rows=[]
for i,(n,v,p,fix) in D.items():
    ok=min(v)>=9
    js[i]=[{"rodada":1,"notas":dict(zip(K,v)),"problemas":p,"aprovado":ok}]
    rows.append(f"| {i} {n} | R1 | "+" | ".join(map(str,v))+f" | {'sim' if ok else 'não'} | {fix} |")
    print(i,n,min(v),ok,fix)
json.dump(js,open('qa/objects.json','w',encoding='utf-8'),ensure_ascii=False,indent=1)
new=not os.path.exists('qa/LOG.md')
with open('qa/LOG.md','a',encoding='utf-8') as f:
    if new: f.write("# Log de QA\n")
    f.write("\n## Objects O01–O16, rodada 1 (versions/r1)\nPrimeira rodada: sem melhora a comparar. Testes: qa/qa_test.py (pivôs, ilhas soltas, 96 px claro/escuro, régua ../blender); renders em qa/renders/. Desempenho é estimativa (sem aparelho).\n\n")
    f.write("| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | problema/correção principal |\n|"+"---|"*11+"\n"+"\n".join(rows)+"\n")
