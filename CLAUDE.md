@AGENTS.md

## Economia de uso (regras do usuário, 11/12)
- Use o modelo MAIS BARATO que resolve cada tarefa: leitura, busca, listar arquivos, conferir texto e edição mecânica vão para subagente `executor-rapido` (Haiku) ou `Explore`. `especialista-complexo` (Opus 5.6) só para decisão difícil ou bug crítico. Não rode a sessão inteira num modelo caro à toa.
- NÃO rode testes (`lune run test`) nem `lune run check fix` por conta própria. Só rode quando o usuário ou o coordenador pedir. O coordenador roda o check completo no fim de cada leva. Lógica pura nova ainda precisa de teste escrito, mas a execução fica para quando for pedida.
- Relatório curto: no máximo uma tela. Perguntas ao usuário e PEDIDO DE ASSET no fim.
- Não leia arquivos grandes inteiros nem páginas longas de histórico sem necessidade; busque o trecho.
- Poucas sessões trabalhando ao mesmo tempo (máx. 3). Não mande mensagem a outra sessão só para avisar algo curto: junte vários avisos numa mensagem.
