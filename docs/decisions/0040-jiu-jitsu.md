# 0040 · Treino de jiu-jitsu

Data: 2026-11-30 · Status: aceita · Complementa 0010 e 0039

> GÁS e TÉC foram substituídos pela 0046: o jiu-jitsu dá Percepção (PER) e um pouco dos outros quatro atributos.

## Contexto
O atleta treina jiu-jitsu fora do app e quer ver esse treino na progressão, sem montar uma sessão de séries.

## Decisão
- Registro manual de jiu-jitsu: duração em minutos e data. O registro sincroniza como as outras tabelas; não há importação do relógio (Garmin ou Apple Saúde).
- XP (`jiuJitsuXp`): só blocos completos de 30 minutos contam, até 180 minutos. Cada bloco dá 150 de XP do atleta,
  120 de GÁS (`conditioning`) e 75 de TÉC. Exemplos: 30 min dá 150/120/75; 45 min também (o bloco incompleto não
  conta); 240 min vale como 180 (900/720/450); zero ou negativo dá 0.
- Valores em `progression.json` (`jiuJitsu`). `jiuJitsuXp` roda em TS e Swift com `jiu-jitsu-xp.json`.
- TÉC (`technique`) fica fora do enum `Attribute`, de `ATTRIBUTES` e do enum `attribute` do Postgres, como o DIS
  (0039). Os cinco atributos de treino não mudam.
- O parâmetro `habitXp` de `progressHistory` e `Progression.history` passa a se chamar `extraXp`: é o XP de
  atleta que não vem de treino nem de atividade (hábitos e jiu-jitsu).
- O jiu-jitsu fica fora da meta semanal, da sequência e dos títulos.
- Subida de nível ou patente causada pelo jiu aparece no modal ao salvar o registro, diferente dos hábitos, cuja
  subida é silenciosa. (Desde a 0048, o modal fecha e a janela do Sistema abre sobre a Home; hábito também abre.)
- Só registro manual; excluir é lógico e não há edição. Tudo é derivado dos registros (0010).

## Consequências
Excluir um registro antigo reduz o XP já visto. É esperado: nada é guardado, tudo é recalculado.
