# 0044 · Site com o mesmo visual do app

Data: 2026-12-17 · Status: aceita (pedido do Leo). Complementa a 0043.

## Contexto
A 0043 deu ao app um visual próprio (preto, branco, arredondado) e deixou o site na marca antiga (osso, vermelho, cantos
entalhados, fontes de display). O site passou a destoar do app que ele apresenta.

## Decisão
- O site usa `packages/design-tokens/app-tokens.json`, por `apps/web/src/tokens.ts`. Cores, espaços, raios e traços vêm
  de lá; o site não escreve valor literal.
- Cards com raio `radius-lg` e borda fina, itens de lista com `radius-md`, botões e chips em cápsula. Sem sombra,
  gradiente ou brilho.
- Fonte do sistema (San Francisco nos aparelhos Apple), sem caixa alta. Sem fontes externas.
- Wordmark em texto simples, sem 不屈 e sem vermelho. Ícone do site é o ensō branco do app.
- Patentes na landing vêm de `progression.json`: de Recruta a Herói de Guerra, mais o prestígio (0041).
- `tokens.json` e `design-system.md` continuam sendo a marca (peças, vestuário), fora do site e do app.

## Consequências
Mudar `app-tokens.json` muda o app e o site juntos. As capturas de tela do site precisam ser refeitas com o visual novo
sempre que o app mudar.
