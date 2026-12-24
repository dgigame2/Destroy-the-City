import json
K="fidelidade silhueta proporcao materiais movimento legibilidade desempenho".split()
D={
"O01":([9,9,9,9,9,9,9],["Sem bloqueio."],"Para-lamas dianteiros integrados, para-choque mais alto."),
"O07":([9,9,9,9,9,9,9],["Sem bloqueio. Opcional: waffle um tom mais claro."],"Cone reto com bola creme; lê como sorvete em 96 px."),
"O08":([9,9,9,9,9,9,9],["Sem bloqueio. Opcional: bandeja atrás da moldura um tom mais claro."],"Vitrine vazada, comida visível, ilha solta corrigida."),
"O09":([9,9,9,9,9,9,9],["Sem bloqueio."],"Asa mais grossa, faixas azul/coral na asa."),
"O11":([9,9,9,9,9,9,9],["Sem bloqueio. Limites para o animador: quando Boom >= +12, Stick <= +12 (Boom+12 com Stick+25 corta o Chassis, 16 pares). Stick +25 sozinho, Boom+20/Stick+12 e Boom+12/Stick+12 limpos. Boom negativo: preferir >= -15 (contato com Cab cresce de 25 para 64 pares em -25, sem defeito visível no render)."],"Caçamba aberta, cotovelo acima da cabine, colisão com esteira resolvida."),
}
js={i:[{"rodada":3,"notas":dict(zip(K,v)),"problemas":p,"melhorou":u,"aprovado":min(v)>=9}] for i,(v,p,u) in D.items()}
json.dump(js,open('qa/objects_r3.json','w',encoding='utf-8'),ensure_ascii=False,indent=1)
