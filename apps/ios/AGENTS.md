# App iOS (`apps/ios`)

Complementa o `AGENTS.md` da raiz. Regras visuais e de voz: `docs/design/app-design-system.md`.

## Estrutura

- `project.yml`: projeto XcodeGen. O `.xcodeproj` não é versionado; os alvos do `make` o geram. Arquivo Swift novo
  entra sozinho, pela pasta.
- `HTS/`: o app, fino. `App/` (estado global, dados de demonstração), `Navigation/` (`RootView`, rotas),
  `Screens/` (uma pasta por área; tela `XScreen` com modelo `XModel` `@Observable`), `Components/`, `Resources/`.
- `HTSKit/`: pacote Swift local.
  - `HTSDesign`: tokens gerados (`Generated/Tokens.swift`, nunca edite à mão), `HTSCard`, `HTSButton`, tipografia.
  - `HTSDomain`: tipos e regras puras de progressão. Sem UI e sem banco.
  - `HTSPersistence`: GRDB, migrations, repositórios, `ProgressService`, `UUIDv7`.
  - `HTSAPI`: cliente gerado do OpenAPI.
- `HTSTests/`: testes do app. `HTSKit/Tests/`: testes do pacote.

## Comandos

```
make ios-app-test    testes do app (cerca de 2 min)
make ios-kit-test    testes do HTSKit
make ios-test        os dois; rode antes de qualquer merge (o job iOS do GitHub só roda na main)
make ios-format      formata; rode antes do lint
make ios-lint        swift-format em modo estrito
make ios-build       build para o simulador
make ios-device      instala no iPhone do Leo (usa Local.xcconfig)
```

A saída do `xcodebuild` é longa: mande para um arquivo e leia só as linhas com `error:`, `✘` e `Test run with`.

## Onde cada coisa mora

- O alvo do app não importa GRDB. Consulta, transação e regra que lê o banco ficam no `HTSPersistence`; a tela chama
  um repositório ou o `ProgressService`.
- Valor derivado (XP, nível, rank, atributos, sequência) nunca é coluna: vem do `ProgressService`, calculado dos
  registros (ADR 0010).
- Quando uma gravação precisa do "antes e depois" do progresso (janela de nível, ADR 0048), as duas leituras e a
  gravação ficam na mesma transação: `ProgressService.markHabit`, `markMeal` e `recordJiuJitsu`. Não leia, grave e leia de novo em
  chamadas separadas.
- Em consultas GRDB, compare ids com `uuid.sql`; um `UUID` cru vira blob e não casa.
- Mudou o schema local? Ele espelha o Postgres; o `SchemaParityTests` compara com `packages/contracts/db-schema.json`.
- Regra de progressão muda no Swift (`HTSDomain`) e no TS (`packages/progression`) juntos, com fixture novo.

## Interface

- Só tokens: `Color.hts.*`, `Font.hts(...)` ou `.htsTextStyle(...)`, `HTSSpacing`, `HTSRadius`, `HTSStroke`,
  `HTSOpacity`. Nada de cor, tamanho ou espaçamento literal. Token novo entra em
  `packages/design-tokens/app-tokens.json`, depois `pnpm sync:shared`.
- Azul (`primary`) em botão, progresso e seleção. Texto usa `text` e `secondary`, nunca `primary`. Cor de rank só no
  `RankBadge` (e na borda e no brilho da janela de nível quando o rank sobe).
- Sem sombra, gradiente ou brilho, exceto em `LevelUpView` (ADR 0048).
- Texto em pt-BR, sem caixa alta, sem exclamação, sem emoji; botão começa por verbo. O String Catalog
  (`HTS/Resources/Localizable.xcstrings`) tem pt-BR como idioma de origem.
- Números com `.monospacedDigit()`.
- Respeite `accessibilityReduceMotion` em qualquer animação e dê rótulo de acessibilidade ao que não é texto.

## Armadilhas já encontradas

- `.htsTextStyle` fixa a altura da linha. Com `.minimumScaleFactor`, o texto grande encolhe; use `.fixedSize()`.
- Apresentar um `fullScreenCover` enquanto um `sheet` ainda está fechando pode ser descartado. Guarde o valor e
  apresente no `onDismiss` do sheet (veja `HomeScreen`).
- Botão que grava de forma assíncrona precisa ignorar o segundo toque enquanto o primeiro salva.
- Dentro de `extension [Attribute: Int]`, `Dictionary(grouping:)` infere o tipo errado: escreva o tipo por extenso.

## Testes

- Swift Testing (`@Test`, `#expect`, `#require`). Banco em memória: `AppDatabase.inMemory()` e
  `AthleteRepository(database).ensureLocalAthlete(displayName:)`.
- Escreva o teste antes, veja falhar, depois implemente. Lógica de tela fica no modelo ou em um valor puro, para dar
  para testar sem a view (exemplo: `LevelUp`).
- Animação e layout não têm teste: confira por screenshot.

## Ver a tela no simulador

Não há como tocar na tela por linha de comando; use os argumentos de lançamento de Debug (lista completa no
`README.md`) e tire screenshot:

```
make ios-build
xcrun simctl install <id> <caminho do HTS.app em DerivedData>
xcrun simctl launch <id> com.hardtosubmit.app -HTSSeedDemo YES -HTSOpenPage progress
xcrun simctl io <id> screenshot tela.png
```

Os mais usados: `-HTSSeedDemo YES` (dados de exemplo, sem login), `-HTSInitialTab`, `-HTSOpenPage`,
`-HTSOpenJiuJitsu YES`, `-HTSStartDemoWorkout YES -HTSShowActiveSession YES` (treino em andamento), `-HTSDemoFinish YES`
(conclui o treino), `-HTSDemoLevelUp YES` ou `rank` (janela de nível). Tela nova difícil de alcançar ganha um
argumento de Debug próprio, documentado no README.

Diga sempre quais telas você viu e quais não viu. O que depende de toque, animação, VoiceOver ou do aparelho fica para
o Leo conferir, com o PR em rascunho.
