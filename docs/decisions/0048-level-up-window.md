# 0048 · Janela do Sistema ao subir de nível

Data: 2026-12-25 · Status: aceita (decisão do Leo) · Complementa 0045, 0046 e 0047 · Muda o "silencioso" da 0039, o aviso do modal da 0040 e a tela de novo rank da 0045 · Abre uma exceção à 0043

## Contexto
Subir de nível quase não aparecia: uma linha no cartão de XP do treino, um aviso parado no modal do jiu-jitsu e nada
nos hábitos. O Leo quer um momento próprio, animado, toda vez que o nível sobe, no estilo da janela do Sistema do Solo
Leveling.

## Decisão
- Uma única tela, `LevelUpView`, a "janela do Sistema", para toda subida de nível que nasce de um gesto do atleta:

  | Origem do XP | Comportamento |
  | --- | --- |
  | Treino concluído | Janela antes do resumo "Treino concluído" |
  | Registro de jiu-jitsu | O modal fecha e a janela abre sobre a Home |
  | Hábito que fecha um ciclo | Janela ao marcar, na Home ou na página do hábito |
  | Atividade do Garmin e sincronização | Silencioso |

- Sequência, cerca de 3,5 s: a janela abre de uma linha de luz; "Sistema" e "Você subiu de nível"; o nível antigo dá
  lugar ao novo, com vibração de sucesso; os atributos que ganharam XP enchem um a um; "Faltam N XP para o Rank X"
  (some no rank S); botão "Continuar", o único jeito de fechar. Tocar na tela pula para o fim.
- Quando o rank também sobe, a mesma janela diz "Você subiu de rank", mostra o selo do rank novo e passa a borda e o
  brilho para a cor do rank. A tela separada "Novo rank" deixa de existir.
- Salto de mais de um nível mostra só o nível inicial e o final.
- **Exceção de brilho, só nesta tela:** borda e número luminosos, um clarão radial atrás da janela e o rótulo
  "Sistema" em azul (`primary`), sempre. Tudo por tokens (`radius-glow`, `radius-glow-inner`, `opacity-glow`,
  `opacity-glow-soft`, `window`). O resto do app continua sem sombra, gradiente ou brilho (0043, 0047).
- **Cor de rank fora do selo, só aqui:** quando o rank sobe, a borda e o brilho da janela usam a cor do rank novo.
  Texto nunca usa cor de rank.
- Reduzir Movimento mostra o estado final de uma vez; a vibração continua. O VoiceOver anuncia "Você subiu de nível.
  Nível N." (e o rank, quando muda) e lê cada atributo como "Força, mais 70, nível 3".
- Nada é gravado: a janela nasce de duas leituras do progresso, antes e depois do registro (0010). Para hábito e
  jiu-jitsu, as duas leituras e a gravação acontecem na mesma transação (`ProgressService.markHabit` e
  `recordJiuJitsu`), então uma sincronização ou importação do Garmin não é confundida com o efeito do registro. Se
  uma leitura falhar, o registro continua salvo e a janela só não aparece.
- Um segundo toque no mesmo hábito, enquanto o primeiro ainda salva, é ignorado.
- Desmarcar um hábito nunca mostra a janela. Marcar, desmarcar e marcar de novo mostra de novo: é verdade a cada vez
  e evita guardar "último nível visto".
- Texto em pt-BR, sem caixa alta: nada de "LEVEL UP", arte ou marca do anime.

## Consequências
- Subida de nível por hábito deixa de ser silenciosa (0039) e o aviso dentro do modal de jiu-jitsu sai (0040).
- A linha "Novo nível N" do cartão de XP do treino continua, depois da janela.
- Um treino que cruza a meia-noite pode repetir a janela de uma subida que um hábito ou jiu-jitsu do dia seguinte já
  mostrou. Aceito.
- `-HTSDemoLevelUp YES` (ou `rank`) abre a janela com dados de exemplo, para screenshots.
- Sem som, por enquanto.
