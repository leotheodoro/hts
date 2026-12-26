# 0047 · Azul como cor principal e uma cor por rank

Data: 2026-12-24 · Status: aceita (decisão do Leo) · Substitui a cor principal branca da 0043 · Complementa 0044 e 0045

## Contexto
Depois dos ranks por letra (0045) e dos cinco atributos (0046), o Leo quer que o visual também lembre o Solo Leveling:
um azul amigável no lugar do branco, sem perder o minimalismo da 0043, e uma cor para cada rank, de cinza no E a
amarelo no S.

## Decisão
- `primary` passa de branco a azul, `#3B82F6` (escolhido pelo Leo entre três). É a cor de destaque: botão principal,
  barras e anéis de progresso, item selecionado, aba ativa, check de série feita, ponto do calendário, links.
- Nasce o token `text` (`#F2F4F8`) para o texto principal. Texto corrido, título e número nunca usam `primary`.
- `on-primary` continua escuro (`#0B0B0F`): dá 5.3:1 sobre o azul; branco daria 3.7:1. O rótulo do botão `ghost`, que
  fica sobre `surface-raised`, usa `text` pelo mesmo motivo.
- `line` fica azulada (`#232B40`). Os outros neutros, `danger` e `garmin` não mudam.
- Uma cor por rank, só no selo do rank: `rank-e` `#9CA3AF`, `rank-d` `#4ADE80`, `rank-c` `#2DD4BF`, `rank-b` `#A78BFA`,
  `rank-a` `#FB923C`, `rank-s` `#FACC15`. O selo mostra a letra na cor, fundo na mesma cor com `opacity-rank-fill` e
  contorno fino. A cor nunca é a única informação: a letra e o rótulo "Rank B" continuam.
- O card de nível da Home mostra o selo do rank no lugar do número grande; o título vira "Nível N".
- Só a cor muda. Continuam valendo: sem sombra, gradiente ou brilho; mesmas fontes, raios e espaçamentos.
- O site usa os mesmos tokens (0044): texto em `text`, links em `primary`, letras da lista de ranks na cor do rank.
- Um teste em `packages/design-tokens` confere os contrastes (WCAG) de `on-primary`, `text`, `primary` e de cada
  cor de rank sobre `surface`.

## Consequências
- O app deixa de ser preto e branco. O azul do Garmin (`#007CC3`) continua só no selo e no botão do Garmin; os dois
  azuis convivem nas telas Diário e Integrações.
- O ícone do app vira o ensō azul (`docs/design/app-icon.svg`) e os screenshots do site foram refeitos (#241). O
  favicon e os ícones do site foram trocados depois (#253).
- Na escada de ranks, rank ainda bloqueado apaga o texto, não o selo: a letra colorida perderia o contraste.
- Só a paleta lembra o anime: nenhuma arte, nome de personagem ou marca.
