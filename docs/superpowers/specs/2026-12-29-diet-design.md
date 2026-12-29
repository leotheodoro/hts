# Alimentação

Data: 2026-12-29 · Status: aceita · Issue #256 · ADR 0049

## Por quê

O Leo quer se manter regrado na dieta e ver o progresso: quantos dias completos fez, quantas vezes fez cada
refeição. A dieta entra no jogo, com XP e VIT.

## Objetivos

- Aba Alimentação com a dieta do dia em um card por refeição (café da manhã, almoço, lanche da tarde, janta), com
  itens e macros.
- Tocar no card marca a refeição do dia; o card feito fica com borda e fundo verdes.
- Duas refeições livres por semana, no lugar de um almoço ou de uma janta, em qualquer dia.
- XP alto no dia 100%, XP menor quando falta uma refeição, bônus na semana com os 7 dias completos.
- Progresso na própria aba: dias completos, dias com uma a menos, semanas completas, livres e dias por refeição.

## Fora do escopo

- Editor da dieta no app: ela entra pelo seed.
- A refeição "Durante o jiu": o Leo pediu para tirar da lista.
- Contar calorias ou macros do que foi comido de fato; a refeição é sim ou não.
- Marcar dias anteriores a ontem, lembretes e títulos de dieta.

## Anti-objetivos

- A dieta valer mais que treinar: uma semana perfeita fica perto de três treinos de força.
- Perder o dia por esquecer de abrir o app: por isso dá para marcar ontem.
- Dia antigo virar incompleto quando a dieta muda.

## Abordagens

- **A. Duas tabelas, `meal` e `meal_check` (escolhida).** O mesmo caminho dos hábitos: uma linha por refeição e uma
  por refeição feita no dia, XP calculado por função pura no TS e no Swift, sync por linha. A dieta mora no banco,
  então trocar a dieta não pede uma versão nova do app.
- **B. Dieta fixa no código do app e uma tabela de marcações.** Uma tabela a menos, mas cada ajuste do nutricionista
  viraria uma versão nova do app.
- **Descartada: reusar `habit`.** Hábito não tem itens, macros nem refeição livre, e o XP dele é por ciclo de 7 dias,
  não por dia.

O Leo pediu para implementar depois de fechar as regras; a A foi a escolha do Claude.

## Decidido com o Leo

- Dia 100% é fazer todas as refeições propostas; "Durante o jiu" sai da lista.
- Livre em qualquer dia, só no almoço e na janta, 2 por semana.
- Valores: 100 XP e 100 de VIT no dia completo, 40 e 40 faltando uma, mais 150 XP na semana perfeita.
- A livre conta como refeição feita.
- Card feito em verde (pedido dele).

## Decisões do Claude

- Semana de segunda a domingo, sem acumular livres.
- Marcar hoje e ontem, como nos hábitos.
- A aba fica entre Arcos e Diário, com o símbolo `fork.knife`.
- O card da refeição livre esconde os itens e mostra "Refeição livre"; tocar nele desfaz a marcação.
- Token novo `success` e `success-surface`, só no card feito.
- O progresso fica na própria aba, abaixo das refeições.

Regras, dados e valores: ADR 0049.
