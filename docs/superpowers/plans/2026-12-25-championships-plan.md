# Campeonatos — plano de implementação

Data: 2026-12-25

## Resumo

Transformar "A Batalha" (uma competição por vez) em "Campeonatos" (lista de competições). O modelo de dados `Battle` e
a tabela `battle` não mudam — já suportam múltiplas linhas por atleta. Apenas o iOS muda: persistência, telas e textos
voltados ao usuário.

### O que muda

- Todo texto de interface "A Batalha" → "Campeonatos" (ou "campeonato" no singular quando referir um item).
- O atleta pode cadastrar vários campeonatos; a tela no Perfil vira uma **lista**.
- A Home mostra o **campeonato mais próximo** (futuro) ou o mais recente sem resultado ("Concluir campeonato").
- A Véspera continua baseada no campeonato mais próximo, sem alteração de lógica.
- Rota `.battle` → `.championships` (lista) e nova rota `.championship(UUID)` (detalhe/edição).

### O que NÃO muda

- Tabela `battle` no SQLite e no Postgres (sem migration).
- Schema da API e sincronização (o endpoint genérico já sincroniza battles).
- Modelo `Battle` e `BattleResult` em `HTSDomain` (nomes de código ficam).
- Lógica de `isEve` e `daysUntil` no domínio.
- Título "Pronto para a Batalha" (é nome de conquista, não texto de tela).

---

## Passos de implementação

### 1. `BattleRepository` — novos métodos

**Arquivo:** `apps/ios/HTSKit/Sources/HTSPersistence/BattleRepository.swift`

Adicionar dois métodos, mantendo `current` e `save`:

```swift
/// All live battles of the athlete, ordered: future (ascending by date), then past (descending).
public func all(athleteId: UUID) async throws -> [Battle]

/// Soft-delete: sets deletedAt, keeps the row for sync.
public func delete(_ id: UUID, now: Date = .now) async throws
```

**`all(athleteId:)`**: retorna todos os `Battle` onde `deleted_at IS NULL` e `athlete_id` bate. Ordem: futuros primeiro
(por `date ASC`), passados depois (por `date DESC`). A separação futuro/passado é feita na view, não na query — a
query retorna tudo ordenado por `date ASC` e a view divide.

Implementação sugerida: query simples ordenando por `date ASC`. A tela separa futuros e passados comparando com
`LocalDate.today`.

**`delete(_:now:)`**: mesmo padrão do `HabitRepository.delete` — seta `deletedAt` e `updatedAt` no registro.

**`current` permanece inalterado** — a Home e o ArcsModel continuam chamando `current(athleteId:today:)` para obter o
campeonato mais próximo.

### 2. Testes do repositório

**Arquivo:** `apps/ios/HTSKit/Tests/HTSPersistenceTests/PlanRepositoryTests.swift`

Adicionar à `BattleRepositoryTests`:

- `allReturnsLiveBattlesOrderedByDate`: insere 3 battles (futuro, passado sem resultado, passado com resultado),
  verifica que `all` retorna os 3 na ordem certa e que soft-deleted não aparece.
- `deleteSetsSoftDelete`: insere um battle, chama `delete`, verifica que `all` não retorna mais e que `current` também
  não.

### 3. Rotas

**Arquivo:** `apps/ios/HTS/Navigation/Routes.swift`

```swift
// Substituir:
case battle
// Por:
case championships
case championship(UUID)
```

Atualizar `init?(pageName:)`: trocar `"battle": .battle` por `"championships": .championships`.

Atualizar `navigationDestination` no `TabStack`:

```swift
// Substituir:
case .battle: BattleScreen()
// Por:
case .championships: ChampionshipsScreen()
case .championship(let id): ChampionshipDetailScreen(battleId: id)
```

### 4. Menu do Perfil

**Arquivo:** `apps/ios/HTS/Screens/ProfileScreen.swift`

Linha 144 — trocar:

```swift
row("A Batalha", .battle)
```

por:

```swift
row("Campeonatos", .championships)
```

### 5. Tela de lista: `ChampionshipsScreen`

**Arquivo novo:** `apps/ios/HTS/Screens/Championships/ChampionshipsScreen.swift`

Seguir o padrão do `HabitsScreen`: `DetailScaffold` com título, card com lista, botão de adicionar.

```
Campeonatos                           ← título (.uiTitle)

┌─ HTSCard ────────────────────────┐
│ Próximos                   label │  ← seção, só se houver futuros
│ ────────────────────────────── │
│ Copa HTS          12 dias    > │  ← NavigationLink → .championship(id)
│ Estadual          30 dias    > │
│                                  │
│ Concluídos                 label │  ← seção, só se houver passados
│ ────────────────────────────── │
│ Copa Verão 2026    Ouro      > │  ← resultado ou "Sem resultado"
│ Regional           Prata     > │
└──────────────────────────────────┘

[Adicionar campeonato]               ← HTSButton kind: .ghost
```

Estrutura:

```swift
struct ChampionshipsScreen: View {
    @Environment(AppModel.self) private var app
    @State private var battles: [Battle] = []
    @State private var adding = false

    var body: some View {
        DetailScaffold {
            Text("Campeonatos").htsTextStyle(.uiTitle).foregroundStyle(Color.hts.text)
            // card com a lista
            HTSButton("Adicionar campeonato", kind: .ghost) { adding = true }
        }
        .sheet(isPresented: $adding) {
            ChampionshipFormSheet(battle: nil)
        }
        .task(id: "\(app.athlete?.id.uuidString ?? "")-\(app.dataVersion)") {
            guard let athlete = app.athlete, let database = app.database else { return }
            battles = (try? await BattleRepository(database).all(athleteId: athlete.id)) ?? []
        }
    }
}
```

Dentro do card, separar em dois grupos:

- **Próximos** (`battle.daysUntil(.today) >= 0`): mostrar nome e contagem de dias (igual ao card da Home).
- **Concluídos** (`battle.daysUntil(.today) < 0`): mostrar nome e resultado (`battle.result?.label` ou
  "Sem resultado").

Cada linha é um `NavigationLink(value: Route.championship(battle.id))` com `HStack`, `Chevron`, `minHeight: 52`,
`buttonStyle(.plain)` — idêntico ao padrão do `HabitsScreen`.

Se a lista estiver vazia, não mostrar o card (só o botão).

### 6. Tela de detalhe: `ChampionshipDetailScreen`

**Arquivo novo:** `apps/ios/HTS/Screens/Championships/ChampionshipDetailScreen.swift`

Reaproveita a lógica do `BattleSettings` atual, com ajustes:

```swift
struct ChampionshipDetailScreen: View {
    let battleId: UUID

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var battle: Battle?
    @State private var name = ""
    @State private var date = Date.now
    @State private var error: String?
    @State private var confirmDelete = false

    var body: some View {
        DetailScaffold {
            if battle != nil {
                // Formulário: mesmo layout do BattleSettings atual
                // Título: nome do campeonato, não "Campeonatos"
                // Campos: nome, data
                // Se a data já passou: picker de resultado
                // Botão salvar (se hasChanges)
                // Botão "Excluir campeonato" kind: .destructive com confirmação
            }
        }
        .task { load() }
    }
}
```

Diferenças em relação ao `BattleSettings` atual:

- **Título**: mostrar o nome do campeonato (como o `HabitDetailScreen` mostra o nome do hábito), não "A Batalha".
- **Busca por id**: carregar `battle` fazendo `all(athleteId:)` e filtrando pelo `battleId`, ou adicionar um
  `find(id:)` no repositório (mais limpo). Decisão: adicionar `find(id:)` ao `BattleRepository`.
- **Excluir**: botão "Excluir campeonato" (kind `.destructive`) com `confirmationDialog`, seguido de `dismiss()`.
  Mesmo padrão do `HabitDetailScreen`.
- **Resultado**: quando `daysUntil(.today) <= 0`, mostrar o picker de resultado. Salva imediatamente ao trocar
  (binding direto com `save(result:)`), como hoje.
- **Sem resultado passado**: quando a data já passou e `result == nil`, o label "Sem resultado" aparece no picker
  como hoje. Nenhuma UX especial de "conclusão" é necessária além do picker.

### 7. Formulário de criação: `ChampionshipFormSheet`

**Arquivo novo:** `apps/ios/HTS/Screens/Championships/ChampionshipFormSheet.swift`

Sheet apresentado pelo botão "Adicionar campeonato" da lista. Contém os campos nome e data, com botão
"Cadastrar campeonato".

```swift
struct ChampionshipFormSheet: View {
    let battle: Battle?  // nil = novo; non-nil = edição (pode reaproveitar)

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var date = Date.now
    @State private var error: String?

    var body: some View {
        NavigationStack {
            // Campos de nome e data, botão salvar
            // .toolbar: botão Cancelar à esquerda
        }
    }
}
```

Ao salvar com sucesso, chama `app.noteLocalChange()` e `dismiss()`. O `ChampionshipsScreen` recarrega via
`.task(id: app.dataVersion)`.

**Decisão de design**: a criação é uma sheet (padrão do `HabitNameSheet`), a edição é um push (padrão do
`HabitDetailScreen`). Isso evita empilhar sheets e segue o padrão existente.

### 8. Card da Home — lógica de exibição

**Arquivo:** `apps/ios/HTS/Screens/HomeScreen.swift`

O `battleCard` muda para dois estados:

**Estado 1 — futuro** (como hoje): contagem regressiva, label "Campeonato" (ou "Semana da Véspera" se `isEve`).

**Estado 2 — passado sem resultado** (`daysUntil(.today) < 0 && result == nil`): mostrar "Concluir campeonato" como
label, e ao tocar no card, navegar para `.championship(battle.id)` onde o atleta pode registrar o resultado.

Mudanças concretas:

Linha 25 — condição de exibição do card:

```swift
// Antes:
if let battle = model.battle, battle.daysUntil(.today) >= 0 { battleCard(battle) }

// Depois:
if let battle = model.battle { battleCard(battle) }
```

A condição `daysUntil >= 0` sai porque agora mostramos também battles passados sem resultado (`current` já retorna
esses — a query existente faz exatamente isso).

Função `battleCard` (linhas 184-198) — reformular:

```swift
private func battleCard(_ battle: Battle) -> some View {
    let days = battle.daysUntil(.today)
    let isFuture = days >= 0
    return NavigationLink(value: Route.championship(battle.id)) {
        HTSCard {
            HStack(spacing: HTSSpacing.space4) {
                VStack(alignment: .leading, spacing: HTSSpacing.space1) {
                    Text(verbatim: battle.name).htsTextStyle(.bodyStrong)
                    if isFuture {
                        Text(battle.isEve(.today) ? "Semana da Véspera" : "Campeonato")
                            .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    } else {
                        Text("Concluir campeonato")
                            .htsTextStyle(.caption).foregroundStyle(Color.hts.secondary)
                    }
                }
                Spacer(minLength: 0)
                if isFuture {
                    Text(days == 0 ? "Hoje" : (days == 1 ? "1 dia" : "\(days) dias"))
                        .htsTextStyle(.data)
                }
            }
        }
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .combine)
}
```

Diferenças:

- O card inteiro é um `NavigationLink` para `.championship(battle.id)`.
- Futuro: contagem regressiva (como antes). Label "Campeonato" em vez de "A Batalha".
- Passado sem resultado: label "Concluir campeonato", sem contagem. Tocar abre o detalhe com o picker de resultado.
- Nunca mostra battle passado COM resultado (o `current` do repositório já filtra isso).

### 9. Véspera no ArcsScreen

**Arquivo:** `apps/ios/HTS/Screens/ArcsScreen.swift`

Sem mudança de lógica. O `ArcsModel` já usa `BattleRepository.current()` que retorna o campeonato mais próximo.
O `ArcRow` recebe `eve: battle?.isEve(.today)` — continua funcionando porque `current` ainda retorna o mais
próximo.

Apenas atualizar o comentário do `ArcRow` (linha 93):

```swift
// Antes:
/// The special arc in the week of A Batalha.
// Depois:
/// The special arc in the week of the nearest championship.
```

### 10. Remover `BattleScreen` e `BattleSettings`

**Arquivo:** `apps/ios/HTS/Screens/ProfileScreen.swift`

Apagar:

- `BattleScreen` (linhas 360-364) — substituído por `ChampionshipsScreen`.
- `BattleSettings` (linhas 445-517) — lógica migrada para `ChampionshipDetailScreen` e `ChampionshipFormSheet`.

O comentário na linha 444 (`/// Name, date and result of A Batalha.`) também sai.

### 11. `BattleRepository.find(id:)` — método auxiliar

**Arquivo:** `apps/ios/HTSKit/Sources/HTSPersistence/BattleRepository.swift`

Adicionar para o `ChampionshipDetailScreen` poder carregar um battle específico:

```swift
public func find(id: UUID) async throws -> Battle? {
    try await database.writer.read { db in
        try Battle.filter(Columns.id == id.sql).filter(Columns.deletedAt == nil).fetchOne(db)
    }
}
```

### 12. Atualizar `DemoData`

**Arquivo:** `apps/ios/HTS/App/DemoData.swift`

Linhas 51-54: adicionar um segundo campeonato para o demo mostrar a lista com mais de um item:

```swift
// Campeonato futuro (já existe)
try await BattleRepository(database).save(
    Battle(
        id: UUIDv7.make(), athleteId: athleteId, seasonId: season.id, name: "Copa Hard To Submit",
        date: today.adding(days: 5), createdAt: .now))
// Campeonato passado com resultado (novo)
try await BattleRepository(database).save(
    Battle(
        id: UUIDv7.make(), athleteId: athleteId, seasonId: season.id, name: "Copa Verão 2026",
        date: today.adding(days: -30), result: .gold, createdAt: .now))
```

### 13. Atualizar comentários no domínio

**Arquivo:** `apps/ios/HTSKit/Sources/HTSDomain/Plan/Battle.swift`

Linha 7 — atualizar o doc comment:

```swift
// Antes:
/// A Batalha: the competition that closes the season (...)
// Depois:
/// A championship registered by the athlete (Campeonatos).
```

### 14. Atualizar `HomeScreen` comment

**Arquivo:** `apps/ios/HTS/Screens/HomeScreen.swift`

Linha 183 — atualizar o comentário:

```swift
// Antes:
/// Countdown to A Batalha.
// Depois:
/// Countdown to the nearest championship, or a prompt to conclude a past one.
```

### 15. Argumento de Debug (opcional)

Adicionar `-HTSOpenPage championships` ao mapeamento em `Route.init(pageName:)` (passo 3 já cobre isso).

Considerar se o demo precisa de um argumento `-HTSOpenPage championship` para abrir o detalhe. Provavelmente não é
necessário no primeiro momento — o Leo pode navegar pela lista.

---

## Resumo de arquivos tocados

| Arquivo | Ação |
| --- | --- |
| `HTSPersistence/BattleRepository.swift` | Adicionar `all`, `find`, `delete` |
| `HTSPersistenceTests/PlanRepositoryTests.swift` | Novos testes para `all`, `find`, `delete` |
| `HTSDomain/Plan/Battle.swift` | Atualizar comentário |
| `HTS/Navigation/Routes.swift` | `.battle` → `.championships` + `.championship(UUID)` |
| `HTS/Screens/ProfileScreen.swift` | Menu: "Campeonatos"; remover `BattleScreen` e `BattleSettings` |
| `HTS/Screens/Championships/ChampionshipsScreen.swift` | **Novo** — lista de campeonatos |
| `HTS/Screens/Championships/ChampionshipDetailScreen.swift` | **Novo** — edição/conclusão de um campeonato |
| `HTS/Screens/Championships/ChampionshipFormSheet.swift` | **Novo** — formulário de criação (sheet) |
| `HTS/Screens/HomeScreen.swift` | Card: lógica de dois estados, NavigationLink, label "Campeonato" |
| `HTS/Screens/ArcsScreen.swift` | Comentário |
| `HTS/App/DemoData.swift` | Segundo campeonato no demo |

**Arquivos que NÃO mudam:**

- `HomeModel.swift` — continua chamando `BattleRepository.current()` como hoje.
- `ArcsModel.swift` — idem.
- `DomainLabels.swift` — labels de `BattleResult` (Ouro, Prata, Bronze, Participação) ficam iguais. O título
  "Pronto para a Batalha" é nome de conquista, não texto de tela de campeonato.
- Qualquer coisa na API, Postgres, migrations, `progression.json` ou no site.

---

## Estratégia de testes

### Testes de repositório (HTSKit/Tests)

1. **`allReturnsLiveBattlesOrderedByDate`**: 3 battles (futuro, passado sem resultado, passado com resultado),
   verificar ordem e que soft-deleted não aparece.
2. **`findReturnsLiveBattleById`**: inserir, buscar pelo id, verificar; soft-delete e verificar que retorna nil.
3. **`deleteSetsSoftDelete`**: inserir, deletar, verificar que `all` e `find` não retornam mais.
4. **`currentStillReturnsNearestFuture`** (teste existente — verificar que continua passando sem mudanças).

### Testes existentes que devem continuar passando

- `BattleTests` em `ArcScheduleTests.swift` — `daysUntil` e `isEve` não mudam.
- `BattleRepositoryTests.currentIsTheNextOneOrTheLastWithoutResult` — `current` não muda.

### O que NÃO tem teste automatizado (verificar por screenshot/simulador)

- Layout da lista de campeonatos (vazio, 1 item, 3 itens).
- Card da Home nos dois estados (futuro, passado sem resultado).
- Sheet de criação.
- Detalhe com picker de resultado.

---

## Ordem de execução

1. `BattleRepository` — métodos `all`, `find`, `delete` + testes → verificar que testes existentes passam.
2. Rotas — `.championships`, `.championship(UUID)` + stubs das telas.
3. `ChampionshipsScreen` — lista.
4. `ChampionshipFormSheet` — criação.
5. `ChampionshipDetailScreen` — edição/exclusão/resultado.
6. `HomeScreen` — card com dois estados e NavigationLink.
7. `ProfileScreen` — menu "Campeonatos", remover `BattleScreen`/`BattleSettings`.
8. `DemoData` — segundo campeonato.
9. Comentários e cleanup.
10. `make ios-format && make ios-lint && make ios-test` — tudo verde.

---

## Riscos e questões abertas

1. **NavigationLink no card da Home**: o card da Home hoje não é tocável. Com o NavigationLink, ele precisa estar
   dentro de um `NavigationStack` que tenha `.championship(UUID)` no destino. O `TabStack` da Home já resolve todas
   as rotas, então basta adicionar o case lá. Verificar que o `buttonStyle(.plain)` mantém a aparência sem highlight.

2. **Véspera e dois campeonatos próximos**: se o atleta tem dois campeonatos futuros, `current` retorna o mais próximo.
   A Véspera se ativa para esse mais próximo. Se ele concluir esse e sobrar outro, o próximo assume. Isso já funciona
   pela lógica atual do `current`.

3. **Campeonato passado sem resultado na Home**: o card fica visível até o atleta registrar o resultado. Se ele nunca
   registrar, o card fica lá indefinidamente. Isso é intencional — incentiva a conclusão. O atleta pode excluir o
   campeonato da lista se não quiser concluir.

4. **Performance da lista**: a query `all` retorna todos os battles do atleta. Na prática são poucos (1-5 por ano).
   Não precisa de paginação.

5. **Sync**: a exclusão lógica (soft delete) já é o padrão do app. O sync genérico pega o `updated_at` e manda para
   a API, que respeita `deleted_at`. Nenhuma mudança necessária.
