# Registrar treino de jiu-jitsu

Data: 2026-11-30 · Status: aceita · Issue #230

## Por quê

O Leo treina jiu-jitsu fora do app, e esses treinos não aparecem em lugar nenhum da progressão. Ele quer
registrar as horas de jiu com o mínimo de esforço: um botão na Início, um modal, quantas horas. O jiu deve
contar muito para o GÁS e alimentar um atributo novo, TÉC (Técnica).

## Objetivos

- Registrar um treino de jiu em poucos toques: duração de 30 em 30 minutos, dia de hoje por padrão.
- Cada 30 minutos dá XP do atleta, muito GÁS e TÉC.
- O registro fica no Diário e pode ser excluído.

## Fora do escopo

- Editar um registro (exclui e registra de novo).
- Ler o treino de jiu do Garmin ou do Apple Saúde.
- Detalhes do treino (posições, rolas, faixa, academia).

## Anti-objetivos

- Um toque errado inflar o nível: o registro tem limite de 3 h.
- O jiu mexer na meta semanal, na sequência ou nos títulos dos arcos.
- Contar duas vezes o mesmo treino: só o registro manual conta. O mapeamento de tipos do Garmin continua sem jiu.

## Abordagens

- **A. Tabela nova `jiu_jitsu_training` (escolhida, decisão do Claude).** Um registro por treino: dia e minutos.
  Sincronizada como as outras tabelas do atleta. XP, GÁS e TÉC derivados de `progression.json`.
- **B. Reusar `imported_activity` com `source = "manual"`.** Aproveita o Diário e o cálculo de atividade, mas a
  tabela é só de puxar (ADR 0033), com o id gerado no servidor, e a escala de XP do Garmin não é a do jiu.
  Mudaria a regra da tabela.
- **C. Treino-modelo "Jiu-jitsu" num arco.** Usaria as telas de treino, mas obriga a abrir e concluir uma sessão e
  entraria na meta semanal e na sequência.

## Decidido com o Leo

- Botão "Registrar jiu-jitsu" na Início, abaixo do cartão de hábitos, abre um modal.
- Duração de 30 min a 3 h, de 30 em 30 min. Dia de hoje até 7 dias atrás (hoje por padrão).
- Valores (opção B): **por 30 min, 150 XP do atleta, 120 GÁS e 75 TÉC**. Uma hora: 300 XP, 240 GÁS e 150 TÉC.
- O modal mostra o ganho antes de salvar ("+450 XP · GÁS +360 · TÉC +225").
- Mais de um registro por dia é permitido.
- O registro aparece no Diário ("Jiu-jitsu · 1h30"). Tocando, abre o detalhe com o botão de excluir (exclusão
  lógica). Sem edição.
- Subida de nível ou de patente causada pelo jiu **aparece** ao salvar (ao contrário dos hábitos).
- O jiu é um extra, como a Manutenção e o Garmin: fica fora da meta semanal, da sequência e dos títulos.
- TÉC fica fora do enum `Attribute`, como o DIS: aparece em Atributos e no Progresso, fora do radar.

## Desenho

### Regras (`progression.json`, TS e Swift)

Bloco novo `jiuJitsu`: `blockMinutes: 30`, `maxMinutes: 180`, `athleteXp: 150`, `conditioningXp: 120`,
`techniqueXp: 75` (valores por bloco).

`jiuJitsuXp(minutes)`: blocos = `floor(min(max(minutes, 0), maxMinutes) / blockMinutes)`; devolve
`{ xp, conditioningXp, techniqueXp }` = blocos × cada valor. Fixtures novas em `packages/fixtures/jiu-jitsu-xp.json`.

- XP do atleta: `progressHistory` recebe o XP extra (hábitos + jiu) num só parâmetro, `extraXp` (renomeia o
  `habitXp` de hoje).
- GÁS: cada registro entra em `attributeLevels` como `{ attributes: [conditioning], attributeXp: conditioningXp }`,
  o mesmo caminho das atividades do Garmin.
- TÉC: `ProgressService.technique(athleteId:asOf:)`, no molde de `discipline`.

### Dados

Tabela `jiu_jitsu_training` no Postgres e no SQLite, com as convenções do repo (`id` UUIDv7, `athlete_id`,
`created_at`, `updated_at`, `deleted_at`):

| coluna | tipo | |
| --- | --- | --- |
| `local_date` | `date` | dia local do treino |
| `duration_minutes` | `integer` | múltiplo de 30, de 30 a 180 (checado no app) |

Entra na sync nos dois lados, no fim da lista. Migration no Drizzle e no GRDB, `contracts:generate` +
`sync:shared`.

### Linha do tempo (decisões do Claude)

- No Progresso (comparação com 30 dias atrás), um registro conta quando a meia-noite local do `local_date` é
  anterior ao `asOf`, como os ciclos de hábito.
- Na tela de treino concluído, registros com `created_at` anterior ao início do treino contam no antes e no depois,
  para o treino não ganhar a subida de nível do jiu.
- Ao salvar o jiu, o app compara nível e patente antes e depois. Se subiu, o modal mostra a subida antes de fechar.

### Telas

- **Início:** botão secundário "Registrar jiu-jitsu" (bone, não blood) abaixo do cartão de hábitos.
- **Modal:** título "Treino de jiu-jitsu"; DURAÇÃO com − e + (30 min a 3 h); DIA com hoje, ontem e as datas até 7
  dias atrás; prévia do ganho; botão "Registrar treino". Depois de salvar, se subiu de nível ou patente, mostra
  "NÍVEL N" e a patente nova com o botão "Fechar"; se não, fecha.
- **Diário:** linha com a data, "Jiu-jitsu" e a duração ("1h30"). Detalhe: duração, dia, XP, GÁS e TÉC ganhos e
  "Excluir registro" com confirmação.
- **Atributos (Perfil) e Progresso:** linha TÉC depois de DIS.
- Textos no String Catalog, na voz do design system.

## Deixado para quem implementa

- O controle exato de dia no modal (menu ou lista), dentro dos tokens.
- A ordem do jiu no Diário dentro do mesmo dia.
