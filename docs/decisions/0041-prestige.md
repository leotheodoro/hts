# 0041 · Prestígio automático e patentes até o nível 100

Data: 2026-11-30 · Status: substituída pela 0045 · Complementa 0010 e 0023

## Contexto
A curva de nível não tem teto e a última patente (S, nível 30) chegou cedo demais: o atleta passa dela sem nada novo para buscar.

## Decisão
- Patentes novas em `progression.json`: S+ Major (nível 40), SS Coronel (52), SS+ General (66) e H Herói de Guerra
  (82). As seis anteriores não mudam.
- A volta tem `prestige.cycleLevels: 99` níveis. `cycleXp = xpToCompleteLevel(99)`, 106384 XP com a curva atual; o
  código deriva o valor, não o escreve.
- Prestígio é automático: `athleteLevel(xp) = { prestige: floor(xp / cycleXp), level: levelForXp(xp % cycleXp),
  rank: rankForLevel(level) }`. Ao completar a volta o atleta ganha 1 prestígio e recomeça no nível 1, patente E.
- Só o atleta usa a volta. `levelForXp`, `rankForLevel` e `levelProgress` não mudam; os atributos (inclusive DIS e
  TÉC) seguem a curva sem teto e podem passar do nível 99.
- `progressHistory` (TS) e `Progression.history` (Swift) devolvem `prestige` e o `level` e `rank` da volta.
  `totalXp` continua o XP acumulado de todas as voltas.
- `ProgressService.Completion.prestiged` é verdadeiro quando `after.prestige > before.prestige`. Nesse caso
  `rankedUp` é falso, porque a patente que volta a E não é promoção.
- Valores em `progression.json`; a regra roda em TS e Swift com `athlete-level.json`, `rank-for-level.json` e
  `progress-history.json`.
- Tudo é derivado dos registros (0010): não há coluna de prestígio nem migração.

## Consequências
Excluir registros pode reduzir o prestígio já visto. É esperado: nada é guardado, tudo é recalculado.
