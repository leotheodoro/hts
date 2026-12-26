# Pacotes compartilhados (`packages`)

Complementa o `AGENTS.md` da raiz. Tudo aqui é lido pelo TS e, por cópia gerada, pelo app iOS. Depois de mexer em
qualquer pacote: `pnpm --filter api contracts:generate && pnpm sync:shared` e commite o que mudar. O CI falha se sobrar
diff. Nunca edite à mão as cópias dentro de `apps/ios/HTSKit`.

## `progression`

- `progression.json`: os valores (curva de nível, ranks, XP, pesos de estímulo, hábitos, jiu-jitsu).
- `src/index.ts`: a lógica em TS. A mesma lógica existe em Swift, em `apps/ios/HTSKit/Sources/HTSDomain`.
- **Regra de ouro:** lógica de progressão muda no TS e no Swift juntos, no mesmo PR, com caso novo em `fixtures`. Os
  dois lados rodam os mesmos casos; divergência quebra o CI.
- Entrada inválida tem que dar o mesmo resultado nos dois lados (exemplo: estímulo desconhecido vale zero).
- Decisões que valem: ranks de E a S, S é permanente e o nível não tem teto (ADR 0045); cinco atributos derivados do
  estímulo do bloco, com o maior peso por atributo e nunca a soma (ADR 0046).

## `fixtures`

- Um arquivo JSON por regra, com casos `{ input, expected }`. `README.md` explica o formato.
- Caso novo para cada regra nova e para cada bug corrigido. O nome do caso diz o comportamento.

## `design-tokens`

- `app-tokens.json`: tokens do app e do site (cores, tipografia, espaçamento, raio, traço, opacidade). O gerador em
  `src/` escreve `Tokens.swift`; o site lê o JSON direto.
- `tokens.json`: só a marca (peças e vestuário). O app e o site não usam.
- Cada token tem um `usage` em pt-BR dizendo onde ele pode aparecer. Token de exceção diz a exceção (exemplo: brilho
  "só na janela de nível").
- `test/tokens.test.ts` confere o Swift gerado e os contrastes WCAG. Cor nova de texto ou de fundo entra nesse teste.
- Nome do pacote para o filtro do pnpm: `@hts/design-tokens`.

## `contracts`

- `openapi.json` e `db-schema.json`, gerados pela API. Não edite: mude a rota ou o schema em `apps/api` e gere de novo.
