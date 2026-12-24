import json
K="fidelidade silhueta proporcao materiais movimento legibilidade desempenho".split()
D={
"O01":("Car",[8.5,9,9,9,9,9,9],["Hatch e para-lamas resolvidos. Para-lamas dianteiros ainda são lajes soltas que passam à frente/fora do capô: recuar a ponta dianteira ~0.15 em +Y e reduzir a saliência lateral ~0.08, chanfrando a quina.","Para-choques fino perto da prancha: altura x1.5."],"integrar para-lamas dianteiros; para-choque mais alto","Hatch arredondado, para-lamas, porta, faróis."),
"O02":("Cone",[9,9.5,9.5,9,9,9,9.5],["Sem bloqueio."],"aprovado","Faixas separadas em Bands, anel na base."),
"O03":("Mailbox",[9,9,9,9,9,9,9.5],["Sem bloqueio. Animador: porta abre com Z negativo (-70/-100 limpos); bandeira deve começar baixada (rotação em X) pois o modelo vem levantada."],"aprovado","Bandeira maior, poste mais claro."),
"O06":("Truck",[9,9,9,9,9,9,9],["Sem bloqueio."],"aprovado","Para-lamas, capô, grade, faróis."),
"O07":("IceCreamStand",[8,8,9,9,9,8,9],["Orientação corrigida, mas o perfil côncavo e a haste fina leem como funil/corneta de gramofone. Peça Cone: cone de laterais retas (sem alargar na boca), comprimento ~1.0, raio da boca 0.55, ponta fina curta enterrada 0.15 no prato, inclinação ~35°; waffle mais claro (#E7A84E / #F2C275) e anel de borda mais grosso (0.12); opcional bola creme #FFF0D2 na boca para matar a leitura de funil."],"casquinha reta, curta, clara (lê como funil)","Boca para cima e inclinada; balanço ±3° limpo."),
"O08":("FoodCart",[8.5,9,9,9,9,8.5,9],["Vitrine opaca tampa metade dos hambúrgueres e copos e lê como placa/bandeja. Deixar só a moldura (4 barras 0.06, centro vazio) ou baixar o vidro para altura 0.18 e subir Food 0.12.","Uma ilha de Food flutua 0.034 (x=0.96, z=0.19): baixar."],"vitrine vazada ou mais baixa","Vitrine adicionada, colunas mais grossas; toldo ±5° limpo."),
"O09":("Plane",[8.5,9,8.5,9,9,9,9],["Asas muito melhores, mas ainda lâminas finas de frente/lado: espessura 0.16 -> 0.26, corda na raiz +20%, raiz mais encostada no terço médio.","Acrescentar a faixa azul #27498C/coral na raiz-meio da asa como na prancha."],"asa mais grossa e corda maior na raiz","Asas enflechadas, bocal, moldura do canopy."),
"O10":("OilTank",[9,9,9,9,9,9,9],["Sem bloqueio. Opcional: pés trapezoidais (topo mais largo)."],"aprovado","Stripe separada, mais claro, sapatas, tampas abauladas."),
"O11":("Excavator",[8.5,8.5,9,9,8.5,9,9],["Caçamba é um prisma maciço: sem concha/interior visível (o doc pede scoop interior com brilho de Scrap). Abrir a face superior/traseira e rebaixar um interior #8A5E17; dentes mais grossos (0.16 x 0.12).","Lança no repouso não passa do teto da cabine; na prancha passa bem acima: subir o cotovelo ~0.3.","Colisão com TrackL confirmada: Stick +25° (32 pares); +12° limpo sozinho, mas Boom +20° com Stick +12° também colide (15 pares). Limite para o animador: Boom+Stick somados <= +12°; ou mover a cadeia do braço de x=-0.35 para fora da esteira."],"caçamba aberta, braço mais alto","Mais larga, braço grosso, cabine maior, pistão preso."),
"O14":("ArmoredTruck",[9,9,9,9,9,9,9],["Sem bloqueio. Portas: abertura correta é DoorL +Z e DoorR -Z (render limpo; só contato de dobradiça). A sobreposição a ±90° relatada vem do sentido invertido. Pelo doc ficam fechadas de qualquer forma."],"aprovado","Paleta clara, faróis, para-lamas, 12->7 peças."),
"O15":("BankVault",[9,9,9,9,9,9,9],["Sem bloqueio. Porta abre com Z positivo, Wheel junto no pivô de Door; 60° e 90° sem interseção nova, usar <=60°."],"aprovado","Ouro vivo, rebites, pivô da porta."),
}
js=json.load(open('qa/objects.json',encoding='utf-8'));rows=[]
for i,(n,v,p,fix,up) in D.items():
    ok=min(v)>=9
    js[i]=[e for e in js[i] if e["rodada"]!=2]+[{"rodada":2,"notas":dict(zip(K,v)),"problemas":p,"melhorou":up,"aprovado":ok}]
    rows.append(f"| {i} {n} | R2 | "+" | ".join(map(str,v))+f" | {'sim' if ok else 'não'} | {fix}. Melhorou: {up} |")
    print(i,min(v),ok)
json.dump(js,open('qa/objects.json','w',encoding='utf-8'),ensure_ascii=False,indent=1)
with open('qa/LOG.md','a',encoding='utf-8') as f:
    f.write("\n## Objects, rodada 2 (versions/r2), só os reprovados na r1\nTestes: qa/qa_test2.py; renders em qa/renders/r2/.\n\n| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | problema/correção principal |\n|"+"---|"*11+"\n"+"\n".join(rows)+"\n")
