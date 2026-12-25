# 0039 · Hábitos diários

Data: 2026-11-29 · Status: aceita · Complementa 0010

> O atributo DIS foi substituído pela 0046: o ciclo de hábito dá Vitalidade (VIT).

## Contexto
O atleta quer marcar hábitos fora do treino (água, proteína, creatina) e ver isso na progressão, sem confundir com o
XP de treino.

## Decisão
- Marcação válida é uma `habit_check` sem `deleted_at`, por hábito e por `local_date`. Duas marcações no mesmo dia
  contam uma.
- XP (`habitXp`): em cada sequência de dias seguidos de um hábito, o dia `n` fecha um ciclo quando `n % 7 == 0`.
  O ciclo vale 70 de DIS e 15 de XP do atleta; a partir do dia 30 da sequência, o dobro (dias 35, 42...). O ciclo
  tem a data do dia que o fechou.
- Sequência (`habitStreak`): dias seguidos terminando hoje ou ontem, mais a melhor do histórico. Hoje sem marcação
  não quebra a sequência.
- Valores em `progression.json` (`habit`), incluindo o limite de 5 hábitos ativos. `habitXp` e `habitStreak` rodam
  em TS e Swift com `habit-xp.json` e `habit-streak.json`.
- DIS (disciplina) não entra no enum `Attribute`: a lista de atributos de treino (FOR, EXP, GÁS, COR, MOB) não muda.
  Ele aparece como a linha DIS em Atributos, em Progresso (com a variação de 30 dias) e nos números do detalhe do
  hábito.
- Só dá para marcar hoje ou ontem, e ontem só no detalhe do hábito. A data de criação não limita a marcação: um
  hábito criado hoje pode marcar ontem.
- Tudo é derivado das marcações (0010). Desmarcar um dia no meio de uma sequência a parte em duas e o XP muda junto,
  sem aviso: a subida de XP e de nível é silenciosa. (Desde a 0048, marcar um hábito que faz o nível subir abre a
  janela do Sistema; desmarcar continua sem aviso.)
- Hábito excluído deixa de aparecer e de ser marcado, mas as marcações dele seguem contando para o XP passado.

## Consequências
Desmarcar um dia antigo pode reduzir o XP já visto. É esperado: nada é guardado, tudo é recalculado.
