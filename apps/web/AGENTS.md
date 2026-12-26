# Site (`apps/web`)

Complementa o `AGENTS.md` da raiz. Astro estático, publicado na Vercel a cada push na `main`
(https://hardtosubmit.com).

## Estrutura

- `src/pages/`: `index` (landing), `privacidade` e `privacy`, `suporte`; versão em inglês em `src/pages/en/`.
- `src/components/`: `Landing`, `Privacy`, `Support`. `src/i18n.ts`: todos os textos, em pt-BR e inglês.
- `src/tokens.ts`: lê `packages/design-tokens/app-tokens.json` e expõe como variáveis CSS (`--primary`, `--text`,
  `--rank-e` a `--rank-s`). `src/styles/global.css` usa só essas variáveis.
- `public/screens/`: screenshots do app (`home`, `workout`, `arcs`, `profile`). `public/`: favicon e ícones.

## Comandos

```
pnpm --filter web dev      http://localhost:4321
pnpm --filter web build
```

## Regras

- Mesmos tokens e mesma voz do app (ADR 0044): sem cor literal, sem emoji, sem exclamação. Texto em `--text`, links em
  `--primary`.
- Texto novo entra em `i18n.ts` nos dois idiomas.
- Mudou o que o app mostra (nomes de atributos, ranks, telas)? Atualize os textos em `i18n.ts`, os textos alternativos
  e, se o visual mudou, refaça os screenshots.
- Screenshots: simulador com `-HTSSeedDemo YES`, hora fixa
  (`xcrun simctl status_bar <id> override --time "9:41"`, depois `clear`), sem a barra de treino em andamento, e
  reduzidos para 660 px de largura (`sips --resampleWidth 660`).
- Ícones: gerados a partir do ícone do app (`docs/design/app-icon.svg`), sem canal alfa.
- A política de privacidade descreve o uso real dos dados. Se o app passar a coletar ou enviar algo novo, ela muda
  no mesmo PR.
