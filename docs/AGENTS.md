# Documentação (`docs`)

Complementa o `AGENTS.md` da raiz. Tudo em pt-BR.

## O que é cada coisa

- `product/handoff-produto.md`: fonte de verdade do comportamento do app. Mudou o que o app faz? Mude aqui no mesmo PR.
- `product/handoff-landing-page.md`: o que o site diz.
- `design/app-design-system.md`: visual e voz do app. `design/design-system.md`: a marca.
- `decisions/`: ADRs numeradas, `NNNN-slug-em-ingles.md`. A próxima numeração está no `handoff.md` da raiz.
- `superpowers/specs/`: desenhos aprovados pelo Leo, `AAAA-MM-DD-<tema>-design.md`. `superpowers/plans/`: planos de
  implementação.

## ADRs

- Formato: título `# NNNN · Título`; linha `Data · Status · o que complementa ou substitui`; seções Contexto, Decisão,
  Consequências. Curta, em frases diretas.
- Uma ADR aceita não é reescrita. Quando uma decisão nova muda uma antiga, a nova diz o que muda e a antiga ganha uma
  nota curta entre parênteses apontando para a nova.
- Decisão duradoura tomada durante um ticket vira ADR; decisão pequena vira comentário na issue.
- Exceção a uma regra visual (como o brilho da janela de nível, ADR 0048) precisa de ADR e de menção no
  `app-design-system.md` e no `AGENTS.md` da raiz.

## Desenhos e planos

- O desenho separa o que o Leo decidiu do que o agente propôs, lista objetivos, não objetivos e o que seria um
  fracasso, e diz o que fica a cargo de quem implementa.
- Depois de implementar, o desenho não é atualizado: o que vale passa a ser o código, a ADR e o `handoff-produto.md`.

## Cuidados

- O lint (`pnpm lint`, biome) também lê os arquivos desta pasta. HTML de rascunho ou mockup não entra no repo.
- Ao mudar um nome de produto (atributo, rank, tela), procure o nome antigo em `docs/`, no `README.md`, no
  `handoff.md` e em `apps/web/src/i18n.ts`.
- Mantenha o `handoff.md` da raiz em dia: estado atual, o que falta conferir e a próxima ADR.
