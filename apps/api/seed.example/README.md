# Plano do treinador (seed da API)

Copie esta pasta para `apps/api/seed/` (fora do git) e edite `starter-plan.json` com o programa. `pnpm --filter api db:seed` cria a conta (`SEED_*` no `.env`) e importa o que ainda não existe nela, pelo nome: temporadas novas, arcos novos no fim de uma temporada e arcos livres novos. O que já existe não é alterado. O app recebe tudo pela sincronização depois do login (docs/decisions/0031).

- `seasons`: temporadas em ordem, cada uma com `name` e `arcs` em ordem. A primeira temporada criada fica ativa; dentro dela, o primeiro arco não concluído é o atual e os seguintes ficam bloqueados (docs/decisions/0029).
- `arcs` (no topo): arcos livres, fora de qualquer temporada e sempre disponíveis. São sempre Manutenção (`filler`).

- `kanji`: obrigatório em todo arco, inclusive nos livres.
- `kind` (arco de temporada): `normal`, `special` ou `filler` (Manutenção sem prazo, ignora `weeks`).
- Blocos: `kind` (`activation`, `strength`, `combo`, `chained_combo`, `fight_round`, `conditioning`, `core`, `mobility`, `cardio`) e `attributes` (`strength`, `power`, `conditioning`, `core`, `mobility`).
- Exercícios: `sets` ("3" ou "3 a 4"), `target` na notação da planilha ("8", "6-6-3-3", "12/12", "30-45 s", "máx"), `unit` (`reps`, `seconds`, `minutes`, `meters`; padrão `reps`), `restSeconds` e `video` (link do YouTube) opcionais.

Programas de preparador costumam ser licenciados: não versione o arquivo real.

## Dieta

`diet.json` é a dieta da aba Alimentação (docs/decisions/0049): `meals` em ordem do dia, cada uma com `name`, `items` (`name` e `amount`), `kcal`, `proteinG`, `carbG`, `fatG` e `allowsFree` (padrão `false`; `true` nas refeições que podem virar refeição livre, como almoço e janta). O seed deixa as refeições da conta iguais ao arquivo, pelo nome: cria as novas, atualiza as que mudaram e exclui (exclusão lógica) as que saíram. As marcações já feitas continuam contando.
