# 0046 · Cinco atributos: Força, Agilidade, Percepção, Vitalidade e Inteligência

Data: 2026-12-24 · Status: aceita · Complementa 0010, 0023 e 0045 · Substitui os atributos DIS (0039) e TÉC (0040)

## Contexto
Depois dos ranks por letra (0045), o Leo quer que a ficha do atleta também siga a estrutura do Solo Leveling: cinco
atributos, Força, Agilidade, Percepção, Vitalidade e Inteligência. Os sete de antes (FOR, EXP, GÁS, COR, MOB, mais
DIS dos hábitos e TÉC do jiu-jitsu) saem. Um treino passa a alimentar mais de um atributo, com pesos diferentes.

## Decisão
- Atributos, nesta ordem: FOR (`strength`), AGI (`agility`), PER (`perception`), VIT (`vitality`), INT
  (`intelligence`). São sempre os cinco, cada um com nível próprio na curva do atleta, sem teto (0023).
- O que o bloco guarda deixa de se chamar atributo e passa a ser o **estímulo** (`Stimulus`): `strength`, `power`,
  `conditioning`, `core`, `mobility`. No app: Força, Potência, Cardio, Core, Mobilidade, sempre por extenso, para
  não parecer atributo.
- Sem migração: a coluna `block.attributes`, a coluna `exercise.default_attribute`, o enum `attribute` do Postgres,
  a chave `attributes` do snapshot do plano e o contrato da API continuam com os mesmos nomes e valores. Só o código
  de `packages/progression` e do Swift usa "stimulus". `apps/api` não muda.
- Pesos por série concluída, em `progression.json` (`attributes.stimulus`):

  | Estímulo | FOR | AGI | VIT |
  | --- | --- | --- | --- |
  | Força | 10 | | 6 |
  | Core | 10 | | 6 |
  | Cardio | | 10 | 6 |
  | Potência | | 10 | 6 |
  | Mobilidade | | 3 | 10 |

- Bloco com mais de um estímulo: cada atributo recebe o maior peso entre os estímulos, nunca a soma. Uma série de um
  bloco de Força + Core dá FOR 10 e VIT 6, não FOR 20 e VIT 12.
- Garmin: o tipo da atividade vira estímulos (`activity.stimuli`) e segue os mesmos pesos. A base é
  `round(minutos × attributeXp / minutesPerAttributeXp)` e cada atributo recebe `floor((base × peso + 5) / 10)`.
  Corrida de 20 min: AGI 50, VIT 30.
- Jiu-jitsu, a cada 30 min (até 3 h): PER 120 e 30 para FOR, AGI, VIT e INT, além dos 150 XP do atleta.
- Hábitos: cada ciclo de 7 dias dá VIT 70 (o dobro a partir do dia 30), além dos 15 XP do atleta.
- A Inteligência não tem treino próprio ainda; o Leo vai definir depois.
- Na tela de treino concluído, só as séries do treino contam como ganho: atividades, jiu-jitsu e ciclos de hábito
  anteriores entram no antes e no depois.
- Só a estrutura dos cinco atributos vem do anime: nenhuma arte, nome de personagem ou marca.
- A regra roda em TS e Swift com `attribute-levels.json`, `activity-xp.json`, `jiu-jitsu-xp.json` e `habit-xp.json`.
  Tudo segue derivado dos registros (0010).

## Consequências
- A Vitalidade é de longe o atributo mais alto: quase todo treino dá um pouco, e os hábitos dão muito. É o que o Leo
  pediu.
- A Percepção só sobe com jiu-jitsu registrado; a Inteligência só com os 30 por bloco do jiu-jitsu, até ganhar fonte
  própria.
- Os 75 de TÉC a cada 30 min deixam de existir, e o GÁS do jiu-jitsu vira PER.
- Os níveis são recalculados do histórico: na primeira abertura depois da atualização, o atleta vê os cinco atributos
  já com o que treinou até hoje, e os níveis antigos somem.
- No banco e na API os nomes ainda dizem "attribute" para o que o código chama de estímulo. Renomear coluna e enum é
  outra decisão.
- Os screenshots do site ainda mostram os atributos antigos (#241).
