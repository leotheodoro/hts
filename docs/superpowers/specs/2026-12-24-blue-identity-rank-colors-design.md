# Azul como cor principal e cores de rank

Data: 2026-12-24 · Status: aprovado pelo Leo · Substitui a parte "branco é a cor principal" da ADR 0043; complementa a 0045

## Intenção

O Leo quer que o app deixe de ser preto e branco: um azul amigável no lugar do branco como cor principal, com um pouco
do visual do Solo Leveling, sem perder o minimalismo. Cada rank ganha uma cor, de cinza no E a amarelo no S.

## O que o Leo decidiu

- Só a cor muda: azul nos destaques e borda fina azulada nos cards. Sem brilho, sombra ou gradiente (a regra da 0043
  continua).
- O azul é o elétrico, `#3B82F6` (opção B do mockup).
- Ranks com cor: E cinza e S amarelo.

## Objetivos, não objetivos e o que seria um fracasso

- Objetivo: o azul assume tudo o que hoje é destaque branco (botão principal, barras e anéis de progresso, item
  selecionado, aba ativa, check de série feita, ponto do calendário).
- Objetivo: o selo do rank mostra a cor do rank em todo lugar onde aparece (Home, Progresso, escada de ranks, telas de
  subir de nível e de rank).
- Não objetivo: mudar layout, tipografia, espaçamento, ícone do app ou a marca (`tokens.json`).
- Fracasso: texto corrido azul; azul usado como enfeite em todo lugar; selo do Garmin confundido com o resto.

## Abordagens

1. **`primary` vira o azul e nasce um token `text` (escolhida).** Hoje `primary` é texto e destaque ao mesmo tempo, em
   117 usos. Cada uso é classificado: texto vai para `text`, destaque fica em `primary`. O nome `primary` continua
   significando "a cor principal", e o par `primary` / `on-primary` dos botões segue valendo.
2. Manter `primary` branco para texto e criar `accent`. Menos edições, mas "cor principal" passaria a ser uma cor que
   não é a principal, e a regra do `CLAUDE.md` ficaria confusa.
3. Só o `tint` do SwiftUI. Não alcança barras, anéis e chips, que usam os tokens direto.

## Desenho

Tokens em `packages/design-tokens/app-tokens.json` (decisões do Claude nos valores que o Leo não viu):

| Token | Valor | Uso |
| --- | --- | --- |
| `primary` | `#3B82F6` | Botão principal, progresso, item selecionado, aba ativa |
| `on-primary` | `#0B0B0F` | Texto sobre `primary` (5.3:1; branco daria 3.7:1) |
| `text` (novo) | `#F2F4F8` | Texto principal, no lugar do branco puro |
| `line` | `#232B40` | Borda fina dos cards, agora azulada |
| `rank-e` | `#9CA3AF` | cinza |
| `rank-d` | `#4ADE80` | verde |
| `rank-c` | `#38BDF8` | azul claro |
| `rank-b` | `#A78BFA` | roxo |
| `rank-a` | `#FB923C` | laranja |
| `rank-s` | `#FACC15` | amarelo |

- `background`, `surface`, `surface-raised`, `track`, `secondary`, `tertiary`, `danger` e `garmin` não mudam.
- `RankBadge`: letra na cor do rank, fundo na mesma cor com opacidade baixa e contorno fino na cor. A cor nunca é a
  única informação: a letra continua lá e o VoiceOver lê "Rank B".
- Azul em texto pequeno (rótulo da aba ativa, link) usa `primary`, que dá 4.7:1 sobre `surface`.
- O site usa os mesmos tokens (ADR 0044), então também troca o branco de destaque pelo azul.
- ADR 0047 registra a mudança; `docs/design/app-design-system.md` e `CLAUDE.md` passam a dizer que azul é a cor
  principal e que cor de rank só aparece no selo do rank.

## O que fica com quem implementa

- A classificação de cada um dos 117 usos de `primary` entre texto e destaque.
- A opacidade exata do fundo e do contorno do selo.
- Conferência por screenshots no simulador (Home, Progresso, treino ativo, Perfil) e, antes do merge, no iPhone do Leo.
