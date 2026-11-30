# Patentes até o nível 100 e prestígio

Data: 2026-11-30 · Status: aceita · Issue #232

## Por quê

Com os hábitos e o jiu-jitsu, o XP entra mais rápido, e a última patente (Comandante, nível 30) chega cedo. O nível já
não tem teto, mas depois de Comandante nada novo acontece. O Leo quer que a progressão nunca acabe: mais patentes
até o nível 100 e, dali em diante, prestígios sem fim.

## Objetivos

- Patentes com nome até o nível 99, terminando em Herói de Guerra.
- Ao chegar no nível 100, prestígio automático: volta a Recruta, nível 1, com uma estrela a mais. Para sempre.
- Os atributos não reiniciam.

## Fora do escopo

- Títulos ou recompensas por prestígio. Ranking.
- O SVG definitivo do Herói de Guerra (por enquanto, uma caveira provisória).

## Anti-objetivos

- O prestígio depender de um botão ou de um registro guardado: tudo continua derivado do XP total (ADR 0010).
- Cada volta ficar mais cara que a anterior.
- Os atributos usarem a regra de volta (a curva deles segue sem fim, como hoje).

## Abordagens

- **A. Derivado do XP total (escolhida).** XP de uma volta = XP para completar o nível 99. Prestígio =
  `floor(XP / XP da volta)`; nível e patente saem do resto. Sem tabela nem sync novos.
- **B. Prestígio guardado (data de cada prestígio).** Só faz sentido com prestígio por escolha, que o Leo descartou.
- **Descartada: volta de 110 níveis com Herói de 100 a 110.** O Leo preferiu Herói de 82 a 99 e o prestígio no 100.

## Decidido com o Leo

| Nível | Patente | Marca |
| --- | --- | --- |
| 1 | Recruta | E |
| 5 | Soldado | D |
| 10 | Cabo | C |
| 15 | Sargento | B |
| 22 | Tenente | A |
| 30 | Comandante | S |
| 40 | Major | S+ |
| 52 | Coronel | SS |
| 66 | General | SS+ |
| 82 | Herói de Guerra | caveira (ícone provisório, SVG próprio depois) |

- Prestígio automático ao chegar no nível 100: Recruta, nível 1, com mais uma estrela.
- Cada volta custa o mesmo: `xpToComplete(99)` = 106.384 XP com a curva atual.
- Atributos (FOR, EXP, GÁS, NÚC, MOB, DIS, TÉC) não reiniciam.

## Desenho

### Regras (`progression.json`, TS e Swift, fixtures)

- `ranks` ganha Major (`S+`, 40), Coronel (`SS`, 52), General (`SS+`, 66) e Herói de Guerra (`H`, 82).
- Bloco novo `prestige`: `cycleLevels: 99` (a volta termina ao completar o nível 99).
- Função nova `athleteLevel(xp)` → `{ prestige, level, rank }`: `cycleXp = xpToCompleteLevel(cycleLevels)`,
  `prestige = floor(xp / cycleXp)`, `level = levelForXp(xp mod cycleXp)`, `rank = rankForLevel(level)`.
- `levelForXp` e `rankForLevel` não mudam (os atributos usam `levelForXp`).
- `progressHistory` devolve `level` e `rank` da volta atual e o campo novo `prestige`.
- Swift: `Progression.athleteProgress(xp:)` devolve o progresso dentro da volta (nível, fração da barra) e o
  prestígio. As barras de XP do atleta usam essa função; as de atributo continuam com `levelProgress`.
- Fixtures novas em `packages/fixtures/athlete-level.json`; `rank-for-level.json` ganha as patentes novas.

### Telas

- **Emblema (`RankBadge`):** letras de 1 a 3 caracteres cabem no escudo. Herói de Guerra mostra o asset `rank-hero`
  (caveira em SVG, template, tingida em `bone`). A estrela de topo que hoje marca o S sai; a marca de topo passa
  para o Herói de Guerra.
- **Estrelas de prestígio** ao lado do emblema na Início, no Progresso e no Perfil: `★`, `★★`, `★★★`, e `★4`, `★5`…
  a partir da quarta volta. Sem prestígio, nada aparece.
- **Escada de patentes do Progresso:** as 10 patentes; o "falta X XP" conta dentro da volta atual.
- **Momento do prestígio:** na conclusão do treino e no modal do jiu, quando o prestígio aumenta, aparece
  "PRESTÍGIO" com as estrelas novas e "Recruta", no lugar da subida de patente. Subida vinda de hábito continua
  silenciosa.
- Textos no String Catalog, na voz do design system.

## Deixado para quem implementa

- O desenho da caveira provisória (simples, linhas retas, no estilo do app).
- Tamanho e cor das estrelas dentro dos tokens (sem `blood`).
