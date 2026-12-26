# API (`apps/api`)

Complementa o `AGENTS.md` da raiz. Hono + Drizzle sobre Postgres; em produção, Render (API) e Neon (banco).

## Estrutura

- `src/app.ts`, `src/index.ts`: app e servidor. `src/routes/`: `auth`, `account`, `athletes`, `sync`, `integrations`,
  `health`. `src/auth/`: sessão. `src/garmin/`: integração Garmin. `src/sync.ts`: sincronização com o app.
- `src/db/schema.ts`: fonte do schema. `drizzle/`: migrations geradas.
- `scripts/`: `migrate`, `seed`, `reset`, geração do OpenAPI e do `db-schema.json`.
- `seed/`: programas do treinador, fora do git (conteúdo licenciado). Modelo em `seed.example/`.
- `test/`: Vitest contra um Postgres de verdade (`hts_test`); suba o `docker compose up -d` antes.

## Comandos

```
pnpm dev                               API em http://localhost:8787
pnpm --filter api test
pnpm --filter api db:generate          migration nova a partir do schema
pnpm --filter api db:migrate
pnpm --filter api contracts:generate   openapi.json e db-schema.json em packages/contracts
pnpm --filter api db:seed              só no banco local
```

## Regras

- Todo dado é do atleta da sessão: toda consulta filtra por `athlete_id` (ADR 0031). Não existe cadastro; as contas
  vêm do seed.
- Convenções de tabela (PK UUIDv7 gerada no cliente, `created_at`, `updated_at`, `deleted_at`, datas em UTC, `numeric`
  para carga e dinheiro) estão no `AGENTS.md` da raiz. Exclusão é lógica.
- Valor derivado (XP, nível, rank, atributos, sequência) não vira coluna.
- Mudou rota ou schema: `pnpm --filter api db:generate` (se for schema), depois
  `pnpm --filter api contracts:generate && pnpm sync:shared`, e commite o resultado. O SQLite do app precisa espelhar
  a mudança (`apps/ios/HTSKit/Sources/HTSPersistence`), senão o `SchemaParityTests` quebra.
- Garmin: o acesso depende da aprovação do programa de desenvolvedores. Enquanto ela não sai, só o que funciona com
  payloads de exemplo. Se o uso de dados mudar, a política de privacidade do site muda junto.

## Produção

- Nunca rode `db:seed` nem `db:reset` contra a produção. O seed regrava nome, e-mail e senha da conta.
- Programa novo do treinador: entra em `seed/starter-plan.json` e vai para a produção por um script temporário que
  chama só `importStarterPlan`; o Leo roda o comando e o script é apagado depois. Um arco que já tem treinos feitos
  nunca é regravado pelo import.
- Qualquer outra escrita em produção: só com pedido explícito do Leo, simulada antes em uma transação que confere as
  contagens e desfaz. Os detalhes e as armadilhas da sincronização estão no `handoff.md`.
- Não edite arquivos de deploy de produção sem o Leo pedir.
