# Hábitos

Data: 2026-11-29 · Status: aceita

## Por quê

Além do treino, o Leo quer manter hábitos diários que levam à vitória: beber 4 L de água, bater a proteína do dia,
tomar a creatina. Hoje o app não registra nada fora do treino. Ele quer ver a constância desses hábitos e que eles
entrem no jogo: um atributo novo, Disciplina, e um pouco de XP do atleta.

## Objetivos

- Até 5 hábitos ativos, criados, renomeados e excluídos numa tela nova do Perfil.
- Marcar cada hábito como feito no dia, com um toque, num cartão da Início.
- Ver a constância: sequência em dias e os últimos 30 dias em quadradinhos.
- Um 6º atributo, **DIS (Disciplina)**, alimentado só pelos hábitos.
- Cada 7 dias seguidos de um hábito dão XP de DIS e um pouco de XP do atleta; a partir do dia 30 da sequência, o
  ciclo vale o dobro.

## Fora do escopo

- Quantidade ou meta numérica dentro do hábito (litros, gramas). O hábito é sim/não; "4 L de água" é o nome.
- Lembretes e notificações.
- Títulos de hábito ("30 dias de creatina"): issue nova, se o Leo quiser.
- Hábitos com frequência diferente de diária (3× por semana, só em dia de treino).
- Mudar a ordem dos hábitos à mão.
- Marcar dias anteriores a ontem.

## Anti-objetivos

- Hábito valer tanto quanto treinar: o XP do atleta vindo dos hábitos fica entre 8% e 17% de uma semana típica de
  treino (cerca de 900 XP com 3 treinos).
- Perder a sequência por esquecer de abrir o app num dia: por isso dá para marcar ontem.
- Perder histórico: excluir é lógico (`deleted_at`), e o XP já ganho continua.
- DIS aparecer como opção de atributo num bloco ou exercício: treino não alimenta Disciplina.

## Abordagens

- **A. Duas tabelas, `habit` e `habit_check` (escolhida).** Uma linha por hábito e uma por dia marcado. Sequência e
  XP são calculados das marcações por uma função pura no TS e no Swift, como as atividades do Garmin. Segue as ADRs
  0009 e 0010 e a sync por linha da 0026. Custo: duas tabelas em Drizzle, migration, GRDB, `SchemaParityTests` e sync.
- **B. Uma tabela `habit` com as datas num JSON.** Uma tabela a menos, mas cada marcação reescreve o hábito inteiro e
  a sync por "última escrita vence" pode perder marcações. Foge do padrão das outras tabelas.
- **Descartada: gravar o XP ganho em linhas** (`habit_reward`). Vai contra "valores derivados não são colunas"
  (0010), e desmarcar um dia exigiria apagar recompensas gravadas.

O Leo escolheu a A.

## Decidido com o Leo

- Hábitos diários, sim/não. Limite de 5.
- Adicionar, editar e excluir no Perfil; marcar na Início.
- Constância visível (opção 2) **e** progressão: atributo novo DIS e um pouco de XP do atleta.
- Valores (por hábito, por ciclo de 7 dias seguidos):

  | Ciclo | DIS | XP do atleta |
  | --- | --- | --- |
  | Até o dia 29 da sequência | 70 | 15 |
  | A partir do dia 30 (×2) | 140 | 30 |

- XP a cada 7 dias seguidos (dia 7, 14, 21, 28, 35...), não só uma vez. Quebrou a sequência, ela volta a zero e o
  multiplicador sai.
- Marcar ontem é permitido; antes disso, não.
- Renomear mantém a sequência. Excluir é lógico, mantém o histórico e o XP já ganho, e libera a vaga.
- DIS vem só dos hábitos, na mesma curva de nível dos outros atributos.
- Cartão da Início: opção A do mockup, lista com caixa (abaixo).
- Tabelas: abordagem A.

## Regras

Datas são `local_date` ("YYYY-MM-DD", fuso do aparelho), como `session.local_date`. "Hoje" vira à meia-noite local.

**Marcação válida:** uma `habit_check` sem `deleted_at`. Duas marcações vivas do mesmo hábito no mesmo dia contam
como uma (pode acontecer com dois aparelhos).

**Sequência de um hábito** (`habitStreak`): o número de dias seguidos com marcação, terminando hoje ou ontem. Hoje
ainda sem marcação não quebra a sequência (vale a de ontem); ontem sem marcação e hoje sem marcação dá 0. Mostra
também a melhor sequência do hábito.

**XP** (`habitXp`): para cada sequência de dias seguidos no histórico de um hábito (inclusive as que já quebraram),
o dia de posição `n` (1, 2, 3...) fecha um ciclo quando `n % 7 == 0`. O ciclo vale `disciplineXp` e `athleteXp`,
multiplicados por `multiplier` quando `n >= multiplierFromDay`. Com os valores acima: os ciclos dos dias 7, 14, 21 e
28 valem 70/15; os dos dias 35, 42... valem 140/30. O XP do ciclo tem a data do dia que o fechou (a data entra no
histórico de nível e no `asOf` da página de progresso, #195). Para comparar com `asOf`, o dia vale a partir da
meia-noite local dele.

"PRÓXIMO XP" no detalhe é `7 - (sequência atual % 7)` dias.

Desmarcar um dia refaz o cálculo: se ele estava no meio de uma sequência, ela se parte em duas e o XP muda junto.
Isso é esperado, porque tudo é derivado.

Hábito excluído: as marcações dele continuam contando para o XP e o DIS passados. Ele não aparece mais na Início nem
na lista do Perfil, e não pode mais ser marcado.

**Valores no `progression.json`:**

```json
"habit": {
  "note": "Hábitos diários (spec 2026-11-29): a cada 7 dias seguidos o hábito dá XP de DIS e um pouco de XP do atleta; a partir do dia 30 da sequência o ciclo vale ×2.",
  "cycleDays": 7,
  "disciplineXp": 70,
  "athleteXp": 15,
  "multiplierFromDay": 30,
  "multiplier": 2,
  "maxActive": 5
}
```

**Fixtures:** `packages/fixtures/habit-xp.json` (XP e DIS de um conjunto de marcações) e `habit-streak.json`
(sequência atual e melhor, com `today`). Casos mínimos: 6 dias (nada), 7 dias (70/15), 14 dias, 29 dias (4 ciclos),
35 dias (4 base + 1 ×2), sequência quebrada e retomada (começa do zero, sem ×2), hoje sem marcação, ontem e hoje sem
marcação, marcação duplicada no mesmo dia, marcação de hábito excluído.

## Dados

Segue a ADR 0009: PK UUIDv7 do cliente, `athlete_id`, `created_at`, `updated_at`, `deleted_at`, nomes iguais no
Postgres e no SQLite.

**`habit`**
- `id`, `athlete_id`, `name` (texto, 1 a 40 caracteres, sem espaços nas pontas), `created_at`, `updated_at`,
  `deleted_at`.
- Ordem na tela: `created_at`.

**`habit_check`**
- `id`, `athlete_id`, `habit_id` (FK para `habit`), `local_date` (`date` no Postgres, "YYYY-MM-DD" no SQLite),
  `created_at`, `updated_at`, `deleted_at`.
- Índice em `(habit_id, local_date)`, sem unicidade (dois aparelhos podem gerar ids diferentes para o mesmo dia; o
  domínio desduplica).
- Marcar: se já existe uma linha do hábito no dia (viva ou excluída), reusa ela e limpa `deleted_at`; senão cria.
  Desmarcar: grava `deleted_at` em todas as linhas vivas do hábito naquele dia (pode haver duplicadas).

**Limite de 5:** o app conta os hábitos vivos antes de criar. O servidor não valida (a sync é upsert por linha, sem
regra de negócio), o que basta com um atleta e um app.

**Sync (ADR 0026):** `habit` e `habit_check` entram em `TABLES` (`apps/api/src/sync.ts`) depois de `battle`, pais
antes de filhos, e nas listas equivalentes do `SyncService` no app. Depois: `pnpm --filter api db:generate`,
`contracts:generate` e `pnpm sync:shared`.

## Atributo DIS

- Nome no código: `discipline`. Sigla na interface: DIS. Nome: Disciplina.
- Fica **fora** do enum `Attribute` (Swift) e de `ATTRIBUTES` (TS): esse enum gera os CHECKs do SQLite e é a lista
  do editor de treino. O DIS é um nível à parte, `level(forXP: disciplineXp)` na mesma curva, calculado dos hábitos.
- **Não** entra no enum `attribute` do Postgres nem nas opções de atributo de bloco e exercício.
- Aparece na tela Atributos e em todo lugar que lista os atributos do atleta hoje, como 6º item.

## XP do atleta

O XP dos ciclos de hábito soma no XP total, no nível e na patente, como as atividades do Garmin já somam
(`ProgressService.history`). A tela "Treino concluído" não muda: o XP de hábito não aparece nela.

Subida de nível ou de patente causada por hábito é silenciosa (decisão do Leo): o cartão do atleta na Início mostra o
nível e a patente novos, sem aviso nem tela de subida. Não há marcador de "já visto".

## Telas

Todos os textos no String Catalog, voz do design system (sem emoji, sem exclamação, botões começam por verbo).
Cores e medidas só por tokens. A caixa marcada é `bone`, não `blood`: hábito não é ação principal nem recorde.

**Início: cartão "HÁBITOS DE HOJE"** (opção A do mockup), abaixo de "ESTA SEMANA".

```
┌──────────────────────────────────────┐╲
│ HÁBITOS DE HOJE                  2/4 │
│──────────────────────────────────────│
│ [✓] Beber 4 L de água        12 dias │
│ [✓] Tomar creatina        34 dias ×2 │
│ [ ] Bater a proteína do dia   6 dias │
│ [ ] Dormir 8 h                     0 │
└──────────────────────────────────────┘
```

- Um hábito ativo por linha, na ordem de criação. Tocar na linha marca ou desmarca **hoje**.
- O nome fica cinza e riscado quando o hábito está feito hoje.
- À direita: a sequência atual em dias e "×2" quando ela está no dia 30 ou depois.
- O contador do topo mostra feitos hoje / ativos.
- Sem hábitos ativos, o cartão não aparece.
- Marcar grava no SQLite na hora e dispara a sync em segundo plano, como os outros registros.

**Perfil: entrada "Hábitos"** na lista do Perfil, que abre a tela Hábitos.

- Título "Hábitos". Cartão "ATIVOS" com o contador `n/5` e um hábito por linha, com chevron.
- Botão "Adicionar hábito" abre um campo de nome com "Salvar". Com 5 ativos, o botão some e aparece o texto
  "Limite de 5 hábitos."
- Nome vazio ou acima de 40 caracteres não salva.

**Detalhe do hábito**

- Título: nome do hábito.
- Cartão com SEQUÊNCIA (atual e melhor), MULTIPLICADOR (×2 desde o dia 30, ou "a partir do dia 30") e PRÓXIMO XP
  ("em n dias", até fechar o próximo ciclo de 7).
- Cartão "ÚLTIMOS 30 DIAS": grade de 30 quadrados, o mais recente por último; marcado em `bone`, vazio em `track`.
  A data de criação não limita nada: um hábito criado hoje pode marcar ontem, e o dia conta para sequência e XP
  (decisão do Claude: no primeiro dia o Leo quer registrar ontem). A grade só mostra as marcações que existem.
- Os quadrados de **ontem** e **hoje** são tocáveis e marcam ou desmarcam o dia. É o único lugar para marcar ontem.
  Os outros são só leitura.
- "Editar nome" (mesmo campo e regras do adicionar) e "Excluir hábito" com confirmação: "O histórico e o XP já
  ganho continuam." Excluir volta para a lista.

## Documentação

- ADR nova `0039-habits.md` com as regras e os valores.
- `docs/product/handoff-produto.md`: hábitos, o 6º atributo e o ajuste em "Toda a progressão vem só de treinar de
  verdade" (agora: treino e hábitos).
- Glossário do `CLAUDE.md`: Hábito = `Habit`, marcação de hábito = `HabitCheck`, DIS = `discipline`.

## Fica para o builder

- Onde exatamente o XP dos hábitos entra em `ProgressService` e no `ProgressHistory` (seguir o caminho das atividades).
- Nome e assinatura das funções puras, desde que TS e Swift rodem as mesmas fixtures.
- Layout do campo de nome (tela própria ou folha), seguindo o padrão de edição já usado no Perfil.
- Divisão em issues e PRs (sugestão: dados e sync; regras e fixtures; DIS; telas).
