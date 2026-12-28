# Disaster Evolution — revisão de 27/12/2026

**Não publicar agora.** A entrada apresentou mais quadros longos na repetição. Os testes não demonstram que as correções causaram essa diferença. Não houve publicação.

## Evidências

O arquivo Errors and warnings by count.csv contém 175 ocorrências no cliente, com 165 avisos e 10 erros. O intervalo do CSV e a versão publicada de cada linha não constam no arquivo. A ordem abaixo considera repetição, impacto e reprodução. O erro do botão ficou acima das texturas porque interrompia toda confirmação de troca testada. FIXED indica reprodução corrigida no Studio, ainda sem confirmação de jogadores na nova versão.

| # | Ocorrências ou medida | Nova? | Grupo | Problema | Onde | O que o jogador percebe | Veredito | Evidência |
|---|---|---|---|---|---|---|---|---|
| 1 | 152 | ? | memória | Orçamento de EditableMesh esgotado | WindMotionPlayer | Sem a peça importada, o objeto usa o efeito simples. Tentativas repetidas podiam causar engasgos. | FIXED | Studio, limite simulado e caminho de cliente publicado. Sem pasta, 3 → 0 tentativas. Sem Cow, 1 → 0. Com todas, 3/3 animações nas duas versões. 135/135 peças presentes. |
| 2 | 10 | ? | entrada | Infinite yield possible — City | OcclusionFade e TornadoClient | A câmera e as colisões aguardam a montagem da cidade. A mensagem sozinha não prova que a partida travou. | FIXED | Duas esperas acima de 5 s → zero. Pastas criadas antes do cálculo do layout. Zero peças com colisão errada nos dois testes. |
| 3 | 3 | ? | interface | WindowFx.burst recebeu nil ao equipar | SkinsMenu → WindowFx | A skin já foi aceita, mas falta o efeito de confirmação no botão. | FIXED | Callback real com confirmação simulada, 10/10 exceções → 0/10. Status SKIN UPDATED nos dois casos. Duas trocas pela interface, Default e Paintball, sem erros. |
| 4 | 7 | ? | texturas | Falha ao carregar SurfaceAppearance | Friend.Head, PullFx.ShockWave e NextForm.Serpent. Também Sparks nos logs. | Rosto, onda do Pull ou detalhes do dragão podem ficar lisos ou perder cor e brilho. | OPEN | Tablet v901 registrou três falhas. Serpent e Sparks têm ColorMap sem TextureID alternativo. Sem confirmação visual no aparelho. |
| 5 | 1 | ? | mapa | Mapa pré-gerado incompatível | CityClient | O jogo refaz o terreno na entrada. A espera pode aumentar. | OPEN | Não havia BakedMap no Studio. O caminho de geração produziu chão, mas a versão do mapa do aviso não foi reproduzida. |
| 6 | 1 | ? | chão | Chão único desatualizado | CityClient | O chão é montado em peças. Pode carregar mais devagar. | OPEN | Validação de versão, mapa e escala descarta a malha incompatível. Sem tempo isolado. |
| 7 | 1 | ? | ruas | Ruas únicas desatualizadas | CityClient | As ruas são geradas por código. Podem aparecer mais tarde. | OPEN | Não houve reprodução com as ruas incompatíveis. Os três avisos de mapa têm a mesma hora de primeira ocorrência. |
| 8 | 15 → 28 | ? | entrada | Quadros acima de 50 ms no primeiro minuto | Studio Windows | O início pode ficar parado por vários segundos. | OPEN | Primeiro PreRender observado em 5,44 → 6,67 s. Mais de 12 mil objetos de PlayerGui entraram no maior quadro nos dois testes. A amostra não isola a causa. |
| 9 | 0 → 1 | ? | partida | Quadros acima de 50 ms em 15 s de ação | Studio Windows | Possível engasgo curto no ataque ou no deslocamento. | OPEN | W, Q e Pull, nível 15. Pior quadro 31,9 → 50,9 ms. Sem quadros longos de 60 a 90 s em repouso. Depois do patch, dois quadros longos entre 1 e 5 min, pior de 222 ms. Falta testar com outros jogadores. |
| 10 | 105 → 110 MB | ? | memória | Memória Lua no primeiro minuto | Studio Windows | Aumento persistente poderia causar engasgos ou fechamento em aparelhos com pouca memória. Não observei fechamento. | OPEN | Com 90 s, 119 → 110 MB. Aos cinco minutos, 99 MB depois das correções. Sem série completa até 15 min ou telefone físico. |

## Como repetir

- Use o place 138021965956889 no Studio. Rode o medidor temporário de quadros no cliente desde ReplicatedFirst. Separe os primeiros 60 s dos 30 s seguintes. Remova o medidor ao terminar.
- As duas execuções comparadas começaram em (424, 3, 526), nível 15, Paintball. Ande com W por 5,8 s, aperte Q aos 2,8 s e segure o Pull por 1,15 s depois de soltar W. Observe 15 s. Distância percorrida de 251 studs em ambas. O XP, o nível e a skin persistiram ao reentrar no ambiente de teste. As sessões de teste usam armazenamento separado.
- Sem as rotinas de verificação rodando ao iniciar, o tempo entre o primeiro quadro medido e a presença de City caiu de 0,94 s para zero. Isso não mede o tempo de montagem do mapa. Havia 8.363 e 8.386 peças de prédios e destroços, respectivamente, todas no grupo CityBuildings e sem colisão. Em outras duas entradas com verificações simultâneas houve 25 e 22 quadros longos na amostra inicial de cada uma.
- Em cópias temporárias de WindMotionPlayer, simule o cliente publicado e limite de malha retornando nil na alocação. Compare Barrel, Cow e Jet com todas as peças, sem a pasta e sem as de Cow. Os clipes usaram 3, 0 e 2 animações detalhadas em ambos os lados. O efeito simples fica a cargo de WindClient. Uma compilação que não inclua WindMotionMeshes perde as animações detalhadas fora do Studio. Confira as 135 peças dos 16 clipes antes de distribuir.
- Em SkinsMenu, teste dez confirmações aceitas com o callback original e a versão nova. Depois abra Index > Cosmetics > Skins e alterne entre Default e Paintball. A seleção voltou para Paintball. O Studio estava minimizado na conferência visual, com a interface visível na captura e os modelos 3D sem renderização verificável.

## Jogadores e acompanhamento

Só havia três sessões nas 24 h consultadas no Roblox. No Windows v901 ocorreram 28 recusas de malha. No tablet Android v901 houve sete recusas, dois avisos City e três falhas de textura. No iPhone v902, em 51 s, nenhum dos sete grupos apareceu. Não há medições de quadro a quadro dessas sessões. Nenhuma delas usou este patch.

Antes de uma publicação futura, confirme no histórico a versão pública a restaurar. A v902 é apenas a mais recente observada nas sessões. Teste em telefone físico e com vários jogadores. Se houver publicação autorizada, confira os erros aos 15 minutos e às 2 horas. Compare ocorrências por 100 partidas, travamentos, saídas precoces e memória por versão e aparelho. Aguarde ao menos 20 sessões por aparelho em cada versão antes de concluir.
