# 0045 · Ranks de E a S, sem nomes militares e sem prestígio

Data: 2026-12-24 · Status: aceita · Substitui 0041 · Complementa 0010 e 0023

## Contexto
O Leo quer que a progressão siga a estrutura do Solo Leveling: um rank por letra, de E a S, e um nível. A temática
militar (Recruta a Herói de Guerra) e a volta de prestígio da 0041 saem. Chegou no S, fica S para sempre.

## Decisão
- Seis ranks em `progression.json`, só com `id` e `minLevel`: E (nível 1), D (5), C (10), B (15), A (22), S (30). Os
  limiares são os mesmos de antes; a curva de nível não muda.
- O rank não tem nome. O app mostra "Rank B"; "patente" deixa de existir nos textos do app, do site e dos docs.
- Sem prestígio: o bloco `prestige`, `cycleXp`, as estrelas e as patentes S+, SS, SS+ e H foram removidos, não
  desligados.
- `athleteLevel(xp) = { level: levelForXp(xp), rank: rankForLevel(level) }`. O nível do atleta não tem teto e nunca
  reinicia; acima do nível 30 o rank é sempre S.
- `progressHistory` (TS) e `Progression.history` (Swift) devolvem `totalXp`, `level` e `rank`, sem `prestige`.
- `ProgressService.Completion`: `leveledUp` compara o nível e `rankedUp` compara o rank. A tela de novo rank aparece
  de D a S; subir de nível já em S não mostra essa tela. (Desde a 0048 não há tela separada: a janela do Sistema
  aparece em toda subida de nível e mostra o rank novo quando ele muda.)
- Só a estrutura de ranks por letra vem do anime: nenhuma arte, nome de personagem ou marca.
- A regra roda em TS e Swift com `athlete-level.json`, `rank-for-level.json` e `progress-history.json`. Tudo segue
  derivado dos registros (0010): sem coluna nova e sem migração.

## Consequências
- O S chega em cerca de 8 meses a 3 treinos por semana (nível 30, a partir de 16.866 XP) e depois dele não há nada novo para buscar além do
  nível. É escolha do Leo, "por enquanto"; o problema que motivou a 0041 volta a existir de propósito.
- O rank é derivado do XP (0010): excluir registros perto do limiar pode levar o atleta de S de volta a A. "S para
  sempre" vale enquanto o XP não cair abaixo de 16.866.
- Quem tinha prestígio passa a ver o nível real do XP total (100 ou mais) e rank S. Ninguém cai de rank nem de nível.
- O escudo com divisas da marca (`docs/design/design-system.md`) continua como está; rever a linguagem visual da marca
  é outra decisão.
