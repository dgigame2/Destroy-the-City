# Plano: tutorial, tela de evolução e avisos (27/12/2026)

Situação: passos 1 a 7 feitos em 27/12. Passo 8: conferido no Studio por partes (PC e 844x390); falta jogar do início ao 2º rebirth com conta nova e em celular de verdade. Check completo OK: 1787 testes, 0 falhas.

## O que o código faz hoje
- **PULL depois da skill:** a dica da skill pode sair no nível 1 (1 s encostado numa construção). A do PULL só sai no nível 2, cede a vez para a skill e some após 9 s.
- **Skill confusa:** a dica diz só `PRESS Q!`, sem mostrar o efeito.
- **Seta troca de alvo enquanto se quebra algo:** "parado" = 8 s sem andar e sem ganhar XP. Quebrar uma construção demorada conta como parado, e a seta procura outro alvo. Ela também aparece por 4 s depois de cada evolução.
- **Equipar:** a seta `EQUIP!` já existe (RebirthGuide), mas some para sempre após 20 s na mesma etapa. Na imagem do usuário ela não aparece; causa ainda não reproduzida.
- **Gears:** melhorar um objeto mostra só um aviso de texto e um som.
- **NEW TORNADO UNLOCKED:** imagem parada que balança, raios feitos de barras, e só duas linhas (DAMAGE e HP). Nada sobre a skill.
- **Avisos:** cartão de 520x190 a 36% da altura (`OrbConfig.Notice`); NEW OBJECT fica 4 s.

## Passos
1. **Ordem PULL -> SKILL.** Dica do PULL primeiro; a da skill só depois de usar o PULL ou de o tempo dele acabar. Arquivos: TutorialClient, Logic/Tutorial, TutorialConfig, teste.
2. **Skill visual.** Mostrar no chão a área que a skill atinge e destacar o que ela pega, com texto curto do efeito. Arquivos: TutorialClient, TutorialConfig (ver se SkillRangeOutline serve).
3. **Tutorial mais livre.** Destruir uma construção conta como atividade: nenhuma seta enquanto há dano. Seta só na 1ª destruição e para quem está perdido. Arquivos: TutorialClient, Logic/Tutorial, teste.
4. **Equipar.** Reproduzir a falha primeiro. Depois: a seta `EQUIP!` volta enquanto o objeto não for equipado. Arquivos: RebirthGuide, TutorialFocus, WindClient.
5. **Melhorar com Gears.** Animação no objeto: brilho, estrela enchendo e bônus antes -> depois. Arquivo: WindClient.
6. **Tela de evolução nova.** Tornado antigo gira, é engolido pelo vento e o novo surge. Abaixo, cartões DAMAGE, HP e SKILL (antiga -> nova, com o que ela faz). Mantém pular, movimento reduzido e soltar o jogador em caso de falha. Arquivos: LevelUpScreen, UiConfig.LevelUp, Logic/LevelUp, teste.
7. **Avisos menores.** Reduzir e subir o cartão, sem cobrir EVOLVE, faixa da orb nem nome da região. Arquivos: OrbConfig.Notice, BigNotice.
8. **Testar.** PC e celular, conta nova até o 2º rebirth; check completo só quando o usuário liberar.

Ordem: 7, 1, 3, 4, 2, 5, 6, 8 (rápidos primeiro; a tela de evolução é a maior).

## Perguntas em aberto (recomendação primeiro)
1. Avisos: A) 35% menores e mais para cima; B) 35% menores no mesmo lugar.
2. Seta para perdidos: A) após 12 s sem andar nem causar dano; B) após 20 s.
3. Dica da skill: A) área no chão + texto curto; B) só a área.
4. Tornado na tela de evolução: A) modelo 3D girando, com a imagem de reserva; B) imagens atuais com animação nova.
5. Tela de evolução: A) só ao virar outra forma, como hoje; B) versão curta também a cada nível.

## Decisões do usuário (27/12)
1A; 2: seta após 10 s; 3B (só a área); 4A com mais mudanças, liberdade criativa; 5A.
