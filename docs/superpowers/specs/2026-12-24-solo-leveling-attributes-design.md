# Atributos do Solo Leveling: Força, Agilidade, Percepção, Vitalidade, Inteligência

Data: 2026-12-24 · Status: aprovado pelo Leo · Complementa a ADR 0045; substitui partes das ADRs 0023, 0039 e 0040

## Intenção

Depois dos ranks (ADR 0045), o Leo quer que a ficha do atleta também siga o Solo Leveling. Os sete atributos de hoje
(FOR, EXP, GÁS, COR, MOB, mais DIS dos hábitos e TÉC do jiu-jitsu) dão lugar a cinco: Força, Agilidade, Percepção,
Vitalidade e Inteligência. Cada tipo de treino alimenta um atributo principal e, com menos peso, um ou mais
secundários.

## Objetivos

- Cinco atributos, nesta ordem: FOR (Força, `strength`), AGI (Agilidade, `agility`), PER (Percepção, `perception`),
  VIT (Vitalidade, `vitality`), INT (Inteligência, `intelligence`).
- Pesos por fonte, decididos pelo Leo (XP de atributo):

| Fonte | FOR | AGI | PER | VIT | INT |
| --- | --- | --- | --- | --- | --- |
| Série de força (`strength`) | 10 | | | 6 | |
| Série de core (`core`) | 10 | | | 6 | |
| Série de cardio (`conditioning`) | | 10 | | 6 | |
| Série de potência (`power`) | | 10 | | 6 | |
| Série de mobilidade (`mobility`) | | 3 | | 10 | |
| Jiu-jitsu, a cada 30 min completos | 30 | 30 | 120 | 30 | 30 |
| Hábito, a cada ciclo de 7 dias seguidos | | | | 70 | |
| Garmin | pelo tipo da atividade, com os pesos de uma série | | | | |

- Inteligência não tem treino próprio ainda (o Leo vai criar depois). Ela aparece na ficha e recebe só os 30 do
  jiu-jitsu.
- Nenhuma migração de banco e nenhuma mudança na API ou no formato de sincronização.

## Fora do escopo

- Treino ou fonte própria de Inteligência.
- Renomear colunas e enum no banco (`block.attributes`, `exercise.default_attribute`, enum `attribute`). Pode virar
  ticket próprio.
- XP do atleta, nível, rank, títulos, sequência e recordes: nada muda. Uma série segue valendo 10 XP do atleta, o
  jiu 150 por 30 min e o hábito 15 por ciclo.
- Arte, nomes de personagens ou marca do anime.

## O que seria um fracasso

- Um plano já criado (inclusive os de produção) deixar de abrir, sincronizar ou dar XP.
- TS e Swift divergirem nos atributos (o CI roda os mesmos fixtures nos dois).
- Sobrar DIS, TÉC, EXP, GÁS, COR ou MOB em tela, texto ou código como atributo.

## Restrições

- Regras em `packages/progression/progression.json`, implementadas em TS e Swift juntos, com fixtures em
  `packages/fixtures` (regra do projeto).
- Tudo é derivado dos registros (ADR 0010): no dia da troca os atributos novos já nascem com o XP do histórico.
- Textos em pt-BR no String Catalog; tokens como única fonte visual; sem emoji, exclamação ou caixa alta.

## Caminhos considerados

1. **Manter o que está gravado e derivar os atributos (escolhido, decisão do Claude; o Leo delegou o como).** Os
   blocos continuam guardando `strength`, `power`, `conditioning`, `core` e `mobility`; no código isso passa a se
   chamar estímulo, e os cinco atributos saem de uma tabela de pesos. Sem migração.
2. O mesmo, renomeando colunas e enum no banco. Nomes corretos, mas migração no Postgres e no SQLite e risco na
   sincronização com o app instalado, por um ganho só de nomenclatura.
3. Regravar os blocos com os atributos novos. Perde informação (potência e cardio virariam "agilidade"; core e força
   virariam "força") e os pesos secundários ainda precisariam do tipo original.

## Desenho

### Vocabulário

- **Estímulo** (`Stimulus`): o que o bloco guarda hoje como "atributo". Valores e nomes gravados não mudam:
  `strength`, `power`, `conditioning`, `core`, `mobility`. Rótulos na interface: Força, Potência, Cardio, Core,
  Mobilidade ("Explosão" vira "Potência" e "Resistência" vira "Cardio", nas palavras do Leo).
- **Atributo** (`Attribute`): os cinco novos. Não é gravado em lugar nenhum.
- O bloco já tem um campo "tipo" (`BlockKind`: Ativação, Força, Combo…). Por isso o campo da criação de treino que
  hoje se chama "Atributo" passa a se chamar "Estímulo". Proposta do Claude.
- No banco, na API e no JSON de sincronização os nomes ficam (`attributes`, `default_attribute`). No código Swift e
  TS as propriedades passam a `stimuli` / `defaultStimulus`, mapeadas para os nomes antigos na codificação.

### Regras (`progression.json`)

- Novo bloco `attributes.stimulus`: para cada estímulo, o XP que uma série concluída dá a cada atributo (a tabela
  acima). `xp.setCompleted` deixa de ser usado para atributos; segue valendo para o XP do atleta.
- `jiuJitsu`: saem `conditioningXp` e `techniqueXp`; entra `attributes` com
  `{ perception: 120, strength: 30, agility: 30, vitality: 30, intelligence: 30 }` por bloco de 30 min.
- `habit`: `disciplineXp` vira `vitalityXp` (70). O multiplicador ×2 a partir do dia 30 continua.
- `activity.attributes` (mapa Garmin) vira `activity.stimuli`, com os mesmos valores de hoje: cada tipo do Garmin
  lista estímulos. Tipo desconhecido não dá atributo.

### Cálculo (TS `attributeLevels`, Swift `Progression.attributeLevels`)

Entrada: séries (`{ stimuli, completed }`) e uma lista de extras por atributo (o que atividades, jiu-jitsu e
hábitos somam). Saída: os cinco atributos com `xp` e `level` (curva do atleta, sem teto, ADR 0023).

- Série concluída: cada atributo recebe o maior peso entre os estímulos do bloco, nunca a soma (ex.: força + core dá
  FOR 10, VIT 6; mobilidade + cardio dá AGI 10, VIT 10). Decisão do Claude no plano, a confirmar com o Leo. Round de luta completo conta como uma série, como hoje.
- Atividade Garmin: `attributeXp` continua sendo `round(minutos × 10 / 4)` (até 60 min). Cada atributo ganha, pelo maior peso entre os estímulos do tipo,
  `floor((attributeXp × peso + 5) / 10)`. Atividade ligada a um treino HTS não dá nada, como hoje.
- Jiu-jitsu: `jiuJitsuXp(minutos)` devolve `{ xp, attributes }`, com cada atributo multiplicado pelos blocos de 30 min.
- Hábito: `habitXp` devolve `vitalityXp` no lugar de `disciplineXp`, por ciclo e no total.

### Persistência (`ProgressService`)

- `attributeLevels(athleteId:asOf:)` passa a devolver os cinco atributos somando treinos, atividades, jiu-jitsu e
  hábitos. `asOf` corta as quatro fontes na mesma data (hoje `discipline` e `technique` já fazem esse corte).
- `discipline(athleteId:asOf:)` e `technique(athleteId:asOf:)` saem.
- `Completion.attributeGains`: os atributos que a sessão alimentou, na ordem FOR, AGI, PER, VIT, INT. Um jiu-jitsu
  registrado no mesmo dia continua fora dos ganhos da sessão.

### App iOS

- **Progresso e Perfil › Atributos:** cinco linhas (FOR, AGI, PER, VIT, INT), sempre as cinco, com nível, barra e a
  variação de 30 dias. As linhas extras "Disciplina" e "Técnica" saem.
- **Criar e editar treino:** o seletor do bloco se chama "Estímulo" e lista Força, Potência, Cardio, Core,
  Mobilidade. O estímulo padrão do exercício no catálogo segue igual.
- **Cabeçalho de bloco** (treino ativo, detalhe de treino): mostra os estímulos, como hoje mostra os atributos.
- **Diário, atividade Garmin e jiu-jitsu:** mostram os atributos que o registro alimenta, derivados dos pesos.
- **Modal de registrar jiu-jitsu e detalhe no Diário:** o resumo passa de "GÁS +120 · TÉC +75" para PER, FOR, AGI,
  VIT e INT com os valores da duração escolhida.
- **Treino concluído:** a lista de atributos que subiram usa os cinco novos.
- **Hábitos:** onde o app fala em DIS ou Disciplina como recompensa, passa a falar em VIT ou Vitalidade.

### Site e docs

- Landing: a lista de atributos vira FOR Força, AGI Agilidade, PER Percepção, VIT Vitalidade, INT Inteligência (pt e
  en: Strength, Agility, Perception, Vitality, Intelligence), e o texto do card de atributos acompanha.
- ADR nova 0046 com esta decisão; 0023 (níveis por atributo) continua valendo para a curva; 0039 e 0040 ganham nota
  de que DIS e TÉC foram substituídos.
- `handoff-produto.md`, `CLAUDE.md` (produto e glossário: Atributo e Estímulo), `app-design-system.md` e a nota de
  `progression.json` atualizados.

## Consequências aceitas pelo Leo

- Vitalidade será o atributo mais alto, com folga: recebe de todos os treinos, do jiu e dos hábitos.
- Percepção só sobe com jiu-jitsu. Os 75 de TÉC por 30 min deixam de existir.
- Os níveis de atributo de hoje somem; os novos são recalculados do histórico inteiro.

## Fica com quem implementar

- Nomes exatos de tipos e funções auxiliares além dos citados (`Stimulus`, `Attribute`, `stimuli`,
  `defaultStimulus`, `vitalityXp`, `attributes.stimulus`).
- Formato compacto do resumo de atributos no modal do jiu-jitsu (cinco valores numa linha ou em linhas).
- Screenshots do site que mostram atributos antigos entram na #241.

## Entrega

Uma issue, uma branch, um PR. Depois de mudar `progression.json` e fixtures:
`pnpm --filter api contracts:generate && pnpm sync:shared`. `make ios-test` local antes do merge. PR fica para o Leo
conferir no iPhone antes do merge.
