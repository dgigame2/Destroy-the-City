# Controle de qualidade

Revisor independente: avalia e registra, NUNCA edita modelo, script de modelagem ou export.
Criador corrige. Repetir até todos os critérios aplicáveis >= 9 (ou o limite de execução; então registrar como pendente).

## Ciclo
1. Criador produz e gera prévias.
2. Revisor abre prancha (`refs/`) e prévia, renderiza ângulos extras se precisar, dá notas.
3. `python lib/snapshot.py <rodada> <grupo>` guarda a versão avaliada em `versions/r<rodada>/`.
4. Criador corrige só o apontado. Revisor reavalia.

## Critérios (0–10; "-" se não se aplica)
fidelidade (à prancha, respeitando as regras 1–23 do documento) · silhueta (reconhecível só pela forma, pequeno) ·
proporcao (escala, envelope, H/R) · materiais (low-poly chapado, DNA dos Objects atuais) · movimento ·
legibilidade (tamanho de jogo, fundo claro e escuro) · desempenho (tris, peças, transparência; sem aparelho real = estimativa).

Nota 9 = pronto para entrar no jogo sem retoque. Não arredondar para cima. Regra obrigatória violada = no máximo 5 em fidelidade.

## Registro
- `qa/<grupo>.json`: {"<ID>": [{"rodada":1,"notas":{...},"problemas":["..."],"aprovado":false}]}
- `qa/LOG.md`: uma linha por ID e rodada (notas, problema principal, o que melhorou).
