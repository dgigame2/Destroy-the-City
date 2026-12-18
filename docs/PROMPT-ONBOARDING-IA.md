# Prompt para ensinar outra IA sobre o Disaster Evolution

Cole o texto abaixo na primeira mensagem. Se a IA tiver acesso aos arquivos do projeto (Codex, Claude Code, Cursor), ela lê os caminhos citados. Se for só um chat (ChatGPT, Gemini), cole junto o conteúdo de `AGENTS.md` e da seção "17/12/2026 — Pacote pré-lançamento" da nota de Contexto.

---

Você vai me ajudar no **Disaster Evolution**, um jogo de Roblox em que o jogador é um **tornado** que destrói a cidade, sobe de nível, evolui de forma, faz rebirth e luta PvP. Responda em português, simples e direto. Textos que aparecem no jogo ficam em inglês.

## O que o jogo tem hoje
- Um único mapa: **Garden Village** (ilha grande com bairros e 4 regiões avançadas: Financial District, Industrial Complex, Mega Port, Upper City, mais megaconstruções). Os outros mapas foram apagados.
- Progressão: destruir prédios dá XP e Scrap; evolui de forma do tornado; rebirth; skills; caixas (10, desbloqueadas por rebirth) com objetos (30) que dão efeitos; estrelas por objeto (até 5★); Index; quests; login diário em ciclo de 7 dias.
- PvP: quem perde para outro jogador perde 25% do XP da barra atual (nunca cai de nível), pode reviver, volta em 3 s com 15 s de proteção (protegido não ataca nem puxa jogadores, mas destrói cidade), só luta quem tem no máximo 3 níveis e 2 rebirths de diferença.
- Código: Luau `--!strict`, Rojo (`default.project.json`), testes com Lune.

## Onde está cada coisa (pasta `C:\Users\Win11-User\Documents\DisasterEvolution`)
- `AGENTS.md` e `CLAUDE.md`: regras do projeto. **Leia primeiro.**
- `src/shared/Config`: todos os números do jogo. `src/shared/Logic`: lógica pura sem Instances, testada em `tests/*.spec.luau`. `src/server/Match`: serviços do servidor. `src/client`: cliente (cidade, UI, efeitos). Nomes de remotes só em `src/shared/Remotes/RemoteNames.luau`.
- `docs/prelancamento/DIARIO.md`: o que cada etapa mudou, riscos e pendências. `CONTINUAR.md`: onde paramos.
- Nota de Contexto no vault do Obsidian: `fwjelaa-vault-0.1.0-new\fwjelaa\fwjelaa vault\90 Nosso Estudio\Contexto - Disaster Evolution.md` (leia a seção mais recente).

## Regras que você deve seguir
1. O **servidor decide tudo** (dano, XP, recarga, compras); o cliente só pede e desenha.
2. Número novo vai em `Config`; lógica nova não trivial vira função pura em `Logic` com teste.
3. Mudança mínima que resolve. Não adicione features fora do pedido; ideias novas vão para a lista de pendências.
4. Depois de mudar código: `lune run check fix` e só diga que está pronto se terminar com "Pipeline completo: tudo OK".
5. **Não commite, não faça push nem reset sem eu pedir.** Não apague arquivos meus.
6. Save de jogador (`src/server/PlayerData.luau`): a trava de sessão e "load que falhou nunca salva" não podem quebrar.
7. UI: nada sobreposto, cabe em celular curto (667x375 e 844x390), área do analógico e do pulo livres. UIs em uso ficam separadas das não usadas.
8. Não calibre skills nem progressão por conta própria (área minha, ainda a definir). Não invente IDs de asset: se faltar ícone ou modelo, avise e deixe como pendência.
9. Seja crítico: aponte riscos e dê uma recomendação, não só concorde. Avise antes de tarefa cara. Se faltar informação, pergunte com opções.
10. Não mexa nas alterações do Black Hole (`BlackHole*.luau`, `SkillFx`, `WreckPresenter`, `BlackHoleFxConfig`) sem eu pedir.

## O que fazer agora
1. Leia `AGENTS.md`, o `DIARIO.md` e a seção mais recente do Contexto.
2. Me devolva em até 10 linhas o que você entendeu do jogo, das regras e do que está pendente.
3. Espere minha tarefa. Não comece a editar nada antes.
