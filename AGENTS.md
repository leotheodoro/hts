# Hard To Submit (HTS)

Instruções para agentes de código (opencode e outros). Este arquivo vale para o repo inteiro. Cada pasta abaixo tem o
seu `AGENTS.md` com o que é específico dela: **leia o da pasta antes de mexer nela.**

| Pasta | Arquivo |
| --- | --- |
| App iOS | `apps/ios/AGENTS.md` |
| API | `apps/api/AGENTS.md` |
| Site | `apps/web/AGENTS.md` |
| Pacotes compartilhados | `packages/AGENTS.md` |
| Documentação e ADRs | `docs/AGENTS.md` |

Estado atual, pendências e cuidados com a produção: `handoff.md`. Setup e argumentos de lançamento: `README.md`.

## Produto

- App iOS nativo para registrar treinos de preparação física para jiu-jitsu, série por série, com timer de descanso.
- Camada de progressão: cada série concluída vira XP, nível, rank (E a S; S é permanente e o nível não tem teto, ADR 0045) e atributos (FOR, AGI, PER, VIT, INT, derivados do estímulo de cada bloco, ADR 0046). Hábitos diários (até 5) dão XP e VIT (ADR 0039). Treinos de jiu-jitsu registrados pela Início dão XP e PER, com um pouco dos outros quatro (ADR 0040). A aba Alimentação mostra a dieta por refeição; o dia com todas as refeições feitas dá XP e VIT, com 2 refeições livres por semana (ADR 0049).
- O atleta organiza os arcos em temporadas (uma ativa por vez; hoje só a Jiu-Jitsu, sem tela de troca, ADR 0042; arcos liberados em ordem; arcos mensais abrem juntos depois dos iniciais, ADR 0035); a Manutenção fica fora delas, sempre disponível. Cada arco tem treinos-modelo e uma duração em semanas.
- Offline-first: o app grava no SQLite local e sincroniza com a API (Postgres) depois.
- Só entra quem tem conta (login por username ou e-mail; contas criadas pelo seed, sem cadastro no app). Hoje é uma conta só, mas todo dado já é multiusuário (`athlete_id`) e a API só serve o atleta da sessão (ADR 0031).

Fontes de verdade: `docs/product/handoff-produto.md` (comportamento), `docs/design/app-design-system.md` (visual e voz do app), `packages/design-tokens/app-tokens.json` (tokens do app e do site, ADR 0044); marca: `docs/design/design-system.md` e `tokens.json`, `docs/decisions/` (ADRs).

## Glossário (nome no código)

| Produto (pt-BR) | Código |
| --- | --- |
| Temporada | `Season` |
| Arco | `Arc` |
| Treino-modelo | `WorkoutTemplate` |
| Bloco | `Block` |
| Exercício (catálogo) | `Exercise` |
| Exercício prescrito | `PrescribedExercise` |
| Treino / sessão | `Session` |
| Série feita | `LoggedSet` |
| Round registrado | `LoggedRound` |
| Recorde (Limite Quebrado) | `PersonalRecord` |
| Batalha | `Battle` |
| Título | `Title` |
| Rank | `Rank` |
| Atributo | `Attribute`: FOR=`strength`, AGI=`agility`, PER=`perception`, VIT=`vitality`, INT=`intelligence` (derivado, nunca gravado) |
| Estímulo | `Stimulus`: `strength`, `power`, `conditioning`, `core`, `mobility` (gravado em `block.attributes` e `exercise.default_attribute`) |
| Sequência | `Streak` |
| Atleta | `Athlete` |
| Hábito | `Habit` |
| Marcação de hábito | `HabitCheck` |
| Treino de jiu-jitsu | `JiuJitsuTraining` |
| Refeição | `Meal` |
| Marcação de refeição | `MealCheck` |

Código, tabelas e identificadores em inglês. Textos de interface em pt-BR, no String Catalog (`apps/ios/HTS/Resources/Localizable.xcstrings`).

## Mapa do repo

```
apps/api/                 API Hono + Drizzle (Postgres). src/, drizzle/ (migrations), Dockerfile
apps/web/                 Site público (Astro, estático): landing, privacidade, suporte. Publicado na Vercel
apps/ios/project.yml      Projeto XcodeGen (o .xcodeproj não é versionado)
apps/ios/HTS/             Target do app: App, navegação, telas. Fino.
apps/ios/HTSKit/          Swift Package local
  HTSDesign               Tokens gerados, HTSCard, HTSRing, HTSButton, controles
  HTSDomain               Tipos e regras puras (progressão). Sem UI, sem banco
  HTSPersistence          GRDB, migrations, repositórios, UUIDv7
  HTSAPI                  Cliente gerado do OpenAPI
packages/design-tokens/   app-tokens.json (app) + gerador (Tokens.swift); tokens.json (marca, fora do app e do site)
packages/progression/     progression.json + lógica TS
packages/contracts/       openapi.json gerado pela API
packages/fixtures/        Casos compartilhados TS/Swift ({ input, expected })
scripts/sync-shared.ts    Gera tokens e copia arquivos compartilhados para o HTSKit
docs/decisions/           ADRs
```

## Comandos

```
pnpm install                     dependências TS
pnpm dev                         API em http://localhost:8787
pnpm --filter web dev            site em http://localhost:4321
pnpm test | pnpm lint | pnpm typecheck
pnpm sync:shared                 gera Tokens.swift e copia progression.json, fixtures e openapi.json
pnpm --filter api db:generate    nova migration a partir de src/db/schema.ts
pnpm --filter api db:migrate     aplica as migrations
pnpm --filter api contracts:generate   openapi.json + db-schema.json em packages/contracts
docker compose up -d             Postgres local (porta 5442 no host)
pnpm --filter api db:seed        cria/atualiza a conta (SEED_* no apps/api/.env) e importa apps/api/seed/starter-plan.json e diet.json
pnpm --filter api db:reset -- --yes   apaga todos os dados (nunca no Render sem o ok do Leo)
make ios-generate | make ios-test | make ios-build
```

Depois de mudar app-tokens.json, progression.json, fixtures, rotas ou schema da API: rode `pnpm --filter api contracts:generate && pnpm sync:shared` e commite o resultado. O CI falha se houver diff.

## Convenções de dados (SQLite e Postgres)

- PK `id` UUIDv7, gerado no cliente.
- Toda tabela de dado do usuário tem `athlete_id`, `created_at`, `updated_at`, `deleted_at` (exclusão lógica). A tabela `athlete` é a raiz, então o próprio `id` é o atleta.
- Datas em UTC: `timestamptz` no Postgres, texto ISO 8601 no SQLite.
- Pesos em kg com decimal (62.5). Carga somada e dinheiro em `numeric` no Postgres, nunca float.
- Valores derivados (XP total, nível, rank, atributos, sequência) não são colunas: são calculados a partir dos registros.
- O schema local espelha o do Postgres: mesmos nomes de tabela e coluna (snake_case, singular). O teste `SchemaParityTests` compara o SQLite com `packages/contracts/db-schema.json`, exportado do Drizzle.
- Enum do Postgres vira TEXT com CHECK no SQLite; `jsonb` vira JSON em TEXT; `date` vira "YYYY-MM-DD".
- Em consultas GRDB, compare ids com `uuid.sql` (texto minúsculo); um `UUID` cru vira blob e não casa.

## Progressão

- Regras em `packages/progression/progression.json` (valores) com implementação em TS (`packages/progression/src`) e em Swift (`HTSDomain`).
- Lógica de progressão muda no TS e no Swift juntos, com fixture novo em `packages/fixtures/`. Os dois lados rodam os mesmos casos; divergência quebra o CI.

## Regras visuais essenciais

- Objetivo: minimalista, sem poluição visual (ADR 0043). Na dúvida, tire.
- Tokens como única fonte: nunca escreva cor, tamanho ou espaçamento literal; use `Color.hts.*`, `Font.hts(...)`, `HTSSpacing`, `HTSRadius`. Mudou o visual? Mude app-tokens.json e rode `pnpm sync:shared`.
- Azul (`primary`) é a cor principal: botão, progresso, seleção. Texto usa `text`, nunca `primary`. Cor de rank (`rank-e` a `rank-s`) só no selo do rank (ADR 0047) e na borda e no brilho da janela de nível quando o rank sobe (ADR 0048). `danger` (vermelho) só em erro e exclusão.
- Cantos arredondados (`HTSCard`, `.hts(HTSRadius.lg)`), botões em cápsula, barra de abas e botão voltar do sistema. Sem sombra, gradiente ou glow, exceto na janela de subida de nível (ADR 0048).
- Fonte do sistema, sem caixa alta e sem zero à esquerda. Números com `.monospacedDigit()`.
- Voz: sem emoji, sem exclamação, botões começam por verbo ("Iniciar treino").

## Fluxo de tickets (GitHub Issues)

- Backlog em GitHub Issues de `leotheodoro/hts`, lido e escrito com `gh`. Labels: `area:*`, `type:*`, `priority:*`, `blocked`.
- Antes de implementar: `gh issue view <N> --comments`. Se os critérios de aceite não estiverem claros, pergunte antes de codar.
- Um ticket por branch: `<N>-<slug-curto>` a partir de `main` (ex.: `12-active-session`).
- PR com `Closes #<N>` no corpo. Decisões tomadas durante o trabalho viram comentário na issue (ou ADR, se forem duradouras).
- O ticket só está pronto com o CI verde no PR. Novo trabalho descoberto vira issue nova, não escopo extra.
- Merge: o agente faz squash merge quando o CI está verde e todos os critérios de aceite estão marcados. O job iOS do GitHub só roda na `main` (e por disparo manual); nos PRs, rode `make ios-test` localmente antes do merge. PR que depende de teste do Leo (ex.: no iPhone) fica em rascunho até o ok dele.
- Quadro: https://github.com/users/leotheodoro/projects/1 (Todo, In Progress, Done). Mova o card ao começar e ao terminar.

## Commits

- Gitmoji: `<emoji> <mensagem curta no imperativo>` em inglês. Ex.: `✨ Add health endpoint`, `🐛 Fix rest timer reset`.
- Commits pequenos, um por etapa.
- Sem linha de co-autor de IA.

## Como o Leo trabalha

- Responda em pt-BR, com textos curtos e diretos. Diga o que foi verificado e o que não foi.
- Mudança de produto ou de visual começa por conversa: entenda o que ele quer, proponha, escreva o desenho em
  `docs/superpowers/specs/AAAA-MM-DD-<tema>-design.md` e só implemente depois do ok. O plano vai em
  `docs/superpowers/plans/`. Escolha visual é dele: mostre opções (mockup ou screenshot) antes de decidir.
- Decisões pequenas dentro de um ticket: escolha o padrão recomendado, registre em comentário da issue ou ADR e siga.
  Liste no fim as decisões que você tomou por ele.
- Backlog autônomo (autorizado pelo Leo em 2026-10-28): terminar um ticket, testar, fazer squash merge e ir para o
  próximo, na ordem `priority:now`, `next`, `later`, por número. Pule issues com `blocked`. Achado novo vira issue no
  fim da fila.
- Merge de PR que não é do backlog autônomo: só quando o Leo pedir. Depois do merge não é preciso esperar o CI da
  `main`.
- Depois de um PR que muda o app, instale no iPhone dele com `make ios-device` quando ele pedir. Se o aparelho estiver
  bloqueado, o app instala mas não abre: avise e siga.
- Revisão: antes de dar um trabalho grande por pronto, releia o diff inteiro com olhos de revisor (ou peça a outro
  agente), corrija o que for importante com um teste que falha primeiro e liste o que ficou de fora.

## Ambiente

- Node 24 (`.nvmrc`). Se não for o padrão do shell: `source ~/.nvm/nvm.sh && nvm use 24`. O pnpm recusa Node antigo.
- Postgres local pelo `docker compose up -d`, na porta **5442** do host. Os testes da API usam o banco `hts_test`.
- Simulador: iPhone 17 Pro Max no runtime iOS 26.5; `scripts/ios-simulator-id.sh` resolve o id. Se os runtimes
  sumirem: `xcodebuild -downloadPlatform iOS -buildVersion 26.5` (cerca de 8,5 GB; confira o disco com `df -h /`).
- No aparelho o app fala com a produção (`https://api.hardtosubmit.com`); no simulador, com `localhost:8787`.
- O repo é público. Nunca versione `.env`, `apps/ios/Local.xcconfig`, `apps/api/seed/` (conteúdo licenciado do
  treinador) nem dados pessoais.

## Verificação antes de dizer "pronto"

```
pnpm test && pnpm lint && pnpm typecheck      tudo que é TS (o lint também lê HTML e JSON dentro de docs/)
pnpm --filter web build                       se mexeu no site
make ios-format && make ios-lint && make ios-test   se mexeu no app ou no HTSKit
pnpm --filter api contracts:generate && pnpm sync:shared && git status --short   não pode sobrar diff gerado
```

Arquivo JSON ou TS escrito à mão: `pnpm exec biome format --write <arquivo>`.

## Produção

Leia a seção "Produção: cuidados" do `handoff.md` antes de qualquer coisa que toque o banco de produção. Em resumo:
nunca `db:seed` nem `db:reset` contra a produção; escrita em produção só com pedido explícito do Leo, com simulação
antes, e é ele quem roda o comando.
