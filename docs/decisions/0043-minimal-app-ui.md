# 0043 · Visual minimalista do app, separado da marca

Data: 2026-12-17 · Status: aceita (decisão do Leo). Substitui a 0022 (barra de abas própria) e a parte do app em `docs/design/design-system.md`. A cor principal branca foi substituída pela 0047 (azul).

## Contexto
O Leo não quer mais o visual "quadrado e vermelho". A referência é o app Dropset: preto, branco como cor principal, cantos arredondados, pouca informação por card, perto do UI kit atual da Apple. O objetivo é ser minimalista, sem poluição visual.

## Decisão
- O app tem tokens próprios, em `packages/design-tokens/app-tokens.json`, com nomes por papel (`background`, `surface`, `primary`…). `tokens.json` fica com a marca e o site, que não mudam.
- Cor principal branca. Vermelho (`danger`) só em erro e exclusão. Oliva, cáqui e `blood` saem do app.
- Fonte do sistema (San Francisco). As fontes da marca saem do pacote do app. Rótulos em minúsculas normais, números sem zero à esquerda.
- Cards com raio contínuo de 26 pt e borda fina; botões em cápsula. O entalhe, a dog tag e a fita de alerta saem do app.
- Barra de abas, botão voltar e gesto de voltar do sistema, com Liquid Glass. `UIDesignRequiresCompatibility` sai do `project.yml`.
- Wordmark, 不屈 e o kanji dos arcos saem das telas. O kanji continua no banco e no formulário de arco.
- A Home vira uma grade: próximo treino, nível, calendário de três meses com a meta da semana, Batalha e hábitos. Registrar jiu-jitsu fica no botão + do topo.
- O ícone do app vira um ensō branco (círculo de um traço só) sobre `background`, no lugar do 不屈 vermelho (escolha do Leo). Fonte: `docs/design/app-icon.svg`.

## Consequências
O app e a marca deixam de ter a mesma cara; o site seguiu a marca até a 0044. O visual da barra e do botão voltar passa a acompanhar as versões do iOS.
