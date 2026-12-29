# Design system do app iOS

Vale só para o app. A marca, as peças e o site seguem `design-system.md`. Decisão: `docs/decisions/0043-minimal-app-ui.md`.

**Objetivo: minimalista, sem poluição visual.** Cada card responde a uma pergunta. Na dúvida, tire.

## Cores

Tokens em `packages/design-tokens/app-tokens.json`, usados como `Color.hts.*`.

- Fundo `background`; cards `surface` com borda `line`; controles sobre eles em `surface-raised`.
- `primary` (azul, `#3B82F6`) é a cor principal: botão principal, progresso, item selecionado, aba ativa, link. Sobre ele, `on-primary` (escuro; branco não tem contraste).
- `text` é o texto principal. Nada que se lê como texto corrido, título ou número usa `primary` (ADR 0047).
- `rank-e` a `rank-s` (cinza, verde, verde-água, roxo, laranja, amarelo) só no selo do rank: letra na cor, fundo com `opacity-rank-fill` e contorno fino.
- Apoio em `secondary`; placeholder, chevron e ícone discreto em `tertiary`.
- `success` (verde) e `success-surface` só no card de refeição feita da aba Alimentação: borda e check em `success`, fundo em `success-surface` (ADR 0049).
- `danger` só em erro e exclusão. Recorde não tem cor própria; item atual e selecionado usam `primary`.
- `garmin` só no botão Conectar Garmin e no selo das atividades importadas.
- Não existe tema claro.

## Tipografia

San Francisco, com `Font.hts(...)` ou `.htsTextStyle(...)`. Números sempre tabulares, sem zero à esquerda (fora de relógio e data). Nada em caixa alta além de siglas (XP, RM, FC).

## Formas

- Cards: `HTSCard`, raio `radius-lg` com curva contínua. Campos: `radius-md`.
- Botões, chips e barras: cápsula. Botão de ícone: círculo de 44 pt (`IconButton`).
- Progresso: `HTSRing` (anel) ou `ProgressBar`. Dias: `DotCalendar`.
- Sem sombra, gradiente ou brilho, com uma exceção: a janela de subida de nível (ADR 0048), que usa os tokens `radius-glow`, `opacity-glow`, `opacity-glow-soft` e `window`. O vidro do sistema fica na barra de abas, no botão voltar e na barra de treino em andamento.

## Ícone do app

Ensō: um círculo de um traço só, em `primary` (azul) sobre `background`. Fonte em `app-icon.svg`; o PNG de 1024 px fica em `AppIcon.appiconset`, sem transparência.

## Composição

- Título grande à esquerda, botões redondos à direita, cards abaixo com `space-3` entre eles.
- Card: um valor ou anel, um título curto, uma linha de apoio.
- Um botão `primary` por tela. Exclusão usa `destructive` e pede confirmação.
- Navegação do sistema: barra de abas, botão voltar, folhas.
- Ícones: SF Symbols.

## Voz

Frases curtas, sem emoji e sem exclamação. Botões começam por verbo: "Iniciar treino".
