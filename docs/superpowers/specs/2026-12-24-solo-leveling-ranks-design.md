# Ranks E a S, sem patentes militares e sem prestígio

Data: 2026-12-24 · Status: aguardando aprovação do Leo · Substitui a ADR 0041

## Intenção

O Leo quer que a progressão siga o Solo Leveling: o atleta tem um rank de E a S e um nível. A temática militar sai.
Chegou no S, fica S para sempre; depois disso só o nível sobe, sem fim. Decisão dele: "manter assim por enquanto",
sem nada novo para perseguir depois do S.

## Objetivos

- Seis ranks: E (nível 1), D (5), C (10), B (15), A (22), S (30). Limiares iguais aos de hoje (escolha do Leo: cerca
  de 8 meses até o S).
- O nível do atleta não tem teto e nunca reinicia.
- Nenhum texto militar no app, no site ou nos docs vivos.

## Fora do escopo

- Nada novo depois do S (sem S+, sem "Monarca", sem estrelas).
- Curva de XP, atributos, títulos, hábitos e jiu-jitsu não mudam.
- Sem arte, nomes de personagens ou marca do anime: só a estrutura de ranks por letra.

## O que seria um fracasso

- O atleta cair de rank ou de nível no dia da troca. Não acontece para quem está abaixo do nível 100 na volta 0.
  Quem já tem prestígio passa a ver o nível real do XP total (100 ou mais) e rank S.
- Sobrar código ou texto de prestígio "desligado".

## Caminhos considerados

1. **Remover de verdade (escolhido, decisão do Claude; o Leo delegou o como).** Apaga prestígio, patentes extras e o
   nome do rank das regras, fixtures e telas. Menos código do que hoje.
2. Desligar por configuração (ciclo de prestígio "infinito"). Diff menor, mas deixa código morto; contra a ADR 0043.
3. Só trocar rótulos, com "Rank E" no campo `name` do `progression.json`. Duplica texto de interface na regra.

## Desenho

**Regras (`packages/progression`, `HTSDomain`), TS e Swift juntos:**

- `progression.json`: `ranks` fica com E, D, C, B, A, S, só `id` e `minLevel` (sem `name`). O bloco `prestige` sai.
  A nota de `level` para de citar "patente".
- `RankId` / `RankID`: só as seis letras. `Rank` perde `name`.
- `athleteLevel(xp)` devolve `{ level: levelForXp(xp), rank }`, sem `prestige`. `cycleXp` sai. O progresso do atleta
  usa `levelProgress(xp)` direto, sem `% cycleXp`.
- `progressHistory` / `Progression.history`: sem `prestige`; `level` e `rank` vêm do XP total. `lapXp` vira o XP total.
- `ProgressService.Completion`: sai `prestiged`; `leveledUp` compara só o nível; `rankedUp` compara só o rank.
- Fixtures: `rank-for-level.json` com casos nos limiares e bem acima de 30 (ex.: 31, 99, 100, 250 → S);
  `athlete-level.json` e `progress-history.json` sem prestígio, com um caso de XP acima de 106384 (antiga volta)
  dando nível 100 ou mais e rank S.

**App iOS:**

- O rank aparece como "Rank B" (texto montado no String Catalog a partir da letra). Onde hoje há
  "Sargento · nível 17" fica "Rank B · nível 17". Proposta do Claude; o Leo não contestou.
- "Patente" vira "Rank" em todos os textos e rótulos de acessibilidade. Proposta do Claude; o Leo não contestou.
- `PrestigeStars` e seus testes saem, com todos os usos (Início, Perfil, Progresso, conclusão de treino, modal do
  jiu). O asset `rank-hero` sai. `RankBadge` e `RankMark` mostram só a letra.
- Progresso: a escada tem 6 degraus; o topo é o S.
- Tela de novo rank: continua para D, C, B, A e S; o ramo de prestígio sai.

**Site (`apps/web`):** a seção "Patentes" vira "Ranks" com a lista E, D, C, B, A, S; o texto "from Recruit to
Commander" vira "from E to S" (pt e en).

**Docs:** ADR nova 0045 (substitui a 0041 e marca ela como substituída); `handoff-produto.md`, `CLAUDE.md`
(produto e glossário: Patente → Rank), `app-design-system.md` e README onde citam patentes ou prestígio.

**Dados:** nada muda no banco nem na API. Tudo é derivado (ADR 0010), sem migração.

## Fica com quem implementar

- Texto exato da tela de novo rank e dos rótulos de acessibilidade, dentro da voz do app.
- Se `lapXp` é renomeado ou removido em favor de `totalXp`.
- Screenshots do site que mostram patentes militares: refazer vira issue separada se der trabalho.

## Entrega

Uma issue em `leotheodoro/hts`, uma branch, um PR. Depois de mudar `progression.json` e fixtures:
`pnpm --filter api contracts:generate && pnpm sync:shared`. `make ios-test` local antes do merge.
