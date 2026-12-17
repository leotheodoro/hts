# 0042 · Só a temporada Jiu-Jitsu, sem tela de temporadas

Data: 2026-12-17 · Status: aceita (decisão do Leo). Substitui em parte a 0034 e a 0036 (telas de temporada).

## Contexto
O Leo vai seguir só a temporada Jiu-Jitsu. Base Performance, Base Performance Express, Power Building, Base Power Legs e Musculação nunca foram treinadas e só ocupavam espaço.

## Decisão
- As cinco temporadas saem do seed e da produção, por exclusão lógica (`deleted_at`) da temporada, dos arcos, dos treinos-modelo, dos blocos e das prescrições. O catálogo de exercícios fica: os nomes são compartilhados com os treinos que continuam.
- O botão "Temporadas disponíveis", a lista de temporadas e a página da temporada saem do app. Com eles saem "Ativar temporada" e "Desativar temporada".
- A aba Arcos continua mostrando a temporada ativa e a seção SEMPRE DISPONÍVEL.
- As tabelas e o `SeasonService` continuam com suporte a várias temporadas, para o caso de outra entrar no futuro.

## Consequências
O app não tem mais como trocar ou desativar a temporada. Se outra temporada entrar, as telas voltam pelo histórico do git.
