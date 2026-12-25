# Janela do Sistema ao subir de nível

Data: 2026-12-25 · Status: aprovado pelo Leo · Complementa 0045, 0046 e 0047; muda o "silencioso" da 0039 e o aviso da 0040

## Intenção

Subir de nível hoje quase não aparece: uma linha "Novo nível 6" no cartão de XP do treino, um aviso estático no modal
do jiu-jitsu e nada nos hábitos. O Leo quer um momento próprio, animado, toda vez que o nível sobe, inspirado na janela
do Sistema do Solo Leveling: o nível antigo vira o novo e o que mudou aparece em sequência.

## O que o Leo decidiu

- O estilo é a "Janela do Sistema com brilho" (opção B do mockup): janela que abre como uma linha de luz, borda e
  número luminosos. É uma exceção à regra "sem brilho" da 0043, só nesta tela.
- Onde aparece:

  | Origem do XP | Comportamento |
  | --- | --- |
  | Treino concluído | Janela antes do resumo "Treino concluído" |
  | Registro de jiu-jitsu | Janela no lugar do aviso estático |
  | Hábito que fecha um ciclo | Janela ao marcar o hábito, na Home ou na página do hábito (deixa de ser silencioso) |
  | Atividade do Garmin | Continua silencioso |

- Quando o rank também sobe, a mesma janela mostra o rank novo; a tela separada "Novo rank" deixa de existir.

## Objetivos, não objetivos e o que seria um fracasso

- Objetivo: uma única tela, `LevelUpView`, usada pelos três caminhos, com a mesma sequência.
- Objetivo: funciona sem animação (Reduzir Movimento) e com VoiceOver.
- Não objetivo: som; animação na subida de nível de um atributo isolado; aviso de nível do Garmin; guardar "último
  nível visto".
- Fracasso: a janela aparecer sem o nível ter subido; aparecer duas vezes para a mesma subida; travar o atleta sem
  botão por mais de alguns segundos; brilho vazando para outras telas.

## Abordagens

1. **Uma view compartilhada, apresentada por quem gravou o registro (escolhida).** Cada caminho já sabe o antes e o
   depois: o treino tem `ProgressService.Completion`; jiu-jitsu e hábito leem o progresso antes e depois de gravar. Eles
   montam um valor `LevelUp` e apresentam a mesma view. Sem estado novo no banco.
2. Um observador central que compara o nível a cada mudança de dados e apresenta a janela. Pegaria também o Garmin e a
   sincronização, que devem ficar em silêncio, e precisaria guardar o último nível visto.
3. Animar dentro das telas que já existem (cartão de XP, modal). Três implementações diferentes do mesmo momento.

## Desenho

### Dado: `LevelUp` (no app, puro, testável)

```swift
struct LevelUp: Hashable, Identifiable {
    struct AttributeGain: Hashable { let attribute: Attribute; let xp: Int; let level: Int; let fraction: Double }
    let levelBefore: Int
    let level: Int
    /// Só quando o rank mudou.
    let newRank: Rank?
    /// Atributos que ganharam XP neste evento, na ordem FOR, AGI, PER, VIT, INT.
    let attributes: [AttributeGain]
    /// Próximo rank e quanto XP falta; nil no rank S.
    let nextRank: (rank: Rank, xpMissing: Int)?
}
```

- Construtor único: `LevelUp(before:after:attributesBefore:attributesAfter:)` a partir de dois `ProgressHistory` e dois
  mapas de atributos; devolve `nil` se `after.level <= before.level`.
- `xp` do atributo é a diferença de XP; `level` e `fraction` são os de depois. Atributo sem ganho não entra.
- Salto de mais de um nível (5 para 7) mostra só o inicial e o final.

### Quem monta

- **Treino:** `SessionCompleteView` monta de `Completion` (`before`, `after`, `attributesBefore`, `attributesAfter`). Se
  houver `LevelUp`, mostra `LevelUpView` primeiro e o resumo depois de "Continuar". `RankUpView` e `RankMark` saem. A
  linha "Novo nível N" do cartão de XP continua.
- **Jiu-jitsu:** `HomeModel.recordJiuJitsu` passa a devolver `LevelUp?` (no lugar de `JiuJitsuLevelUp`), lendo também os
  atributos antes e depois. O modal fecha ao salvar e a Home apresenta a janela.
- **Hábito:** há dois lugares que marcam: `HomeModel.toggle` (hoje) e `HabitDetailScreen` (hoje ou ontem, direto no
  `HabitRepository`). Os dois usam um mesmo ajudante que lê o progresso antes e depois de gravar e devolve `LevelUp?`
  (decisão do Claude, a partir do "toda vez" do Leo: o mesmo gesto não pode ser silencioso em uma tela e não na outra).
  Cada tela apresenta a sua janela. Desmarcar nunca mostra nada. Marcar, desmarcar e marcar de novo no mesmo dia mostra a janela de novo
  (decisão do Claude: é verdade a cada vez e evita guardar estado).
- A Home e a página do hábito apresentam com `fullScreenCover(item:)`; no treino a view fica dentro da tela de conclusão, que já é tela cheia.

### A tela

Fundo `background`. No centro, a janela: cartão com borda e brilho azuis. O mockup que o Leo aprovou (opção B) era um
esboço em HTML da conversa e não fica no repositório; o que ele mostrava está descrito aqui e vale como referência de
layout e de força do brilho:

- Janela centrada na vertical, com cerca de 83% da largura da tela, cantos de card, fundo azul bem escuro.
- Brilho na borda (halo externo e um leve brilho interno), no número novo e no rótulo "Sistema"; um clarão radial
  suave atrás da janela quando o número aparece, que fica fraco depois.
- Dentro, alinhado à esquerda: rótulo "Sistema"; título; linha com o nível antigo (menor, apagado), seta e o nível
  novo (bem grande); divisor; linhas de atributo (nome, barra fina, "+70" à direita); a frase do próximo rank; botão.

Sequência (cerca de 3,5 s no total; tocar em qualquer lugar pula para o estado final):

1. A janela abre: uma linha horizontal de luz que cresce para os lados e depois abre na vertical (0,6 s).
2. "Sistema" (rótulo azul) e "Você subiu de nível" (ou "Você subiu de rank", quando o rank mudou).
3. Nível antigo, seta e o nível novo, grande, que salta com mola; vibração de sucesso nesse instante.
4. Se o rank mudou: o selo do rank novo aparece ao lado do texto "Rank D", e a borda e o brilho da janela passam
   para a cor do rank.
5. Atributos que ganharam XP, um por vez: nome, barra enchendo até a fração atual e "+70".
6. "Faltam 1.576 XP para o Rank C" (omitido no rank S).
7. Botão "Continuar" (primário). É o único jeito de fechar.

- Texto em pt-BR, sem caixa alta, sem exclamação; nada de "LEVEL UP" nem arte ou marca do anime.
- **Reduzir Movimento:** tudo aparece de uma vez no estado final, com o brilho parado; a vibração continua.
- **VoiceOver:** ao abrir, anuncia "Você subiu de nível. Nível 6." (e "Rank D" quando muda); os atributos são lidos como
  "Força, mais 70, nível 3"; o foco vai para "Continuar".
- **Brilho por token:** novos tokens em `app-tokens.json` para o raio e a opacidade do brilho, usados só por
  `LevelUpView`. A cor é `primary` ou a cor do rank. Nenhum literal.
- **Debug:** `-HTSDemoLevelUp YES` (e `-HTSDemoLevelUp rank`) abre a janela com dados de exemplo, para screenshots.

### Docs

ADR 0048: a janela, a exceção de brilho restrita a ela, hábito deixa de ser silencioso (nota na 0039), o aviso do modal
de jiu-jitsu sai (nota na 0040), "Novo rank" sai (nota na 0045), Garmin segue silencioso. `handoff-produto.md`,
`app-design-system.md` e `CLAUDE.md` (regra visual: brilho só na janela de nível) seguem.

## O que fica com quem implementa

- Curvas e tempos exatos de cada passo, dentro de cerca de 3,5 s.
- Nomes e valores dos tokens de brilho.
- Como encadear os passos (uma `Task` com esperas, como o cartão de XP já faz, ou `PhaseAnimator`).

## Testes

- `LevelUp`: sem subida dá `nil`; subida simples; salto de dois níveis; rank novo só quando muda; atributos só com
  ganho e na ordem certa; `nextRank` nil no S e XP faltante correto nos outros.
- Página do hábito: marcar ontem, fechando o ciclo e subindo o nível, devolve `LevelUp`.
- `HomeModel`: marcar o hábito que fecha o ciclo e sobe o nível devolve `LevelUp`; marcar sem subir devolve nada;
  desmarcar devolve nada; `recordJiuJitsu` devolve `LevelUp` com PER entre os atributos.
- A tela em si é conferida por screenshots no simulador (estado final e variante de rank) e no iPhone do Leo.
