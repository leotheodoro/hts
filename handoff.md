# Handoff: HTS em outro Mac

Atualizado em 2026-12-17. Para o Claude (ou pessoa) que assume o projeto a partir de um clone novo.

Leia antes: `CLAUDE.md` (regras, glossário, fluxo) e `README.md` (setup completo). Este arquivo traz só o que falta neles.

> O repositório é **público**. Nunca coloque aqui segredos, dados da conta ou programas de treinador.

## 1. App "não está mais disponível" a cada 7 dias

**Causa:** o app é assinado com um Apple ID gratuito (Personal Team). O perfil de assinatura vale 7 dias. Quando vence, o iOS mostra que o app não está mais disponível. Não é bug nem queda da API, e os dados continuam no aparelho.

**Atenção:** só rodar `make ios-device` **não renova** um perfil que ainda vale. O Xcode reaproveita o perfil do cache, com a data antiga. Para ganhar 7 dias completos, tire o perfil do cache antes.

Com o iPhone conectado (cabo ou mesma Wi-Fi, já pareado) e **desbloqueado**, na raiz do repo:

```sh
bash <<'SH'
for f in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"/*.mobileprovision; do
  security cms -D -i "$f" 2>/dev/null | grep -q 'com.hardtosubmit.app' && mv "$f" "$TMPDIR"
done
make ios-device
SH
```

Confira a nova validade:

```sh
security cms -D -i apps/ios/build/Build/Products/Debug-iphoneos/HTS.app/embedded.mobileprovision \
  | plutil -extract ExpirationDate raw -
```

Se algo falhar:

| Sintoma | O que fazer |
| --- | --- |
| "Installed, but iOS refused to launch it" com `Locked` no log | O app foi instalado. Desbloqueie o iPhone e abra |
| "profile has not been explicitly trusted" | iPhone: Ajustes > Geral > VPN e Gerenciamento de Dispositivo > Apple ID > Confiar |
| "No paired iPhone found" | Conecte por cabo, confie no Mac, ligue o Modo de Desenvolvedor |
| `devicectl` trava depois de atualizar o Xcode | Rode `xcodebuild -runFirstLaunch` e espere terminar |
| Erro de conta ou certificado | Xcode > Settings > Accounts: entre de novo no Apple ID |

**Não apague o app do iPhone para resolver.** Instalar por cima mantém os dados; apagar perde o que ainda não sincronizou.

**Solução definitiva:** Apple Developer Program (pago, anual). O perfil passa a valer 1 ano, e dá para usar TestFlight. Depois de assinar, troque o `HTS_DEVELOPMENT_TEAM` se o Team ID mudar.

### Primeira instalação a partir do Mac novo

1. Antes, abra o app no iPhone com internet e confira a última sincronização no Perfil.
2. No Xcode, entre com o **mesmo Apple ID** do Mac antigo e crie um certificado Apple Development. Com outro Apple ID, o iOS não deixa instalar por cima do app atual.
3. Crie `apps/ios/Local.xcconfig` (seção 2), conecte o iPhone por cabo e rode `make ios-device`.

A instalação feita no Mac antigo em 2026-12-17 vence em **2026-12-24, 12h27** (horário de Brasília).

## 2. O que não vem no clone

Copie do Mac antigo por AirDrop ou gerenciador de senhas, nunca pelo git:

| Arquivo | Para que serve |
| --- | --- |
| `.env` | `DATABASE_URL` de **produção** (Neon), AWS, Garmin |
| `apps/api/.env` | Banco local, porta e conta do seed (`SEED_*`). Modelo: `apps/api/.env.example` |
| `apps/ios/Local.xcconfig` | Team ID. Modelo: `Local.xcconfig.example`; `make ios-team-id` mostra o valor |
| `apps/api/seed/starter-plan.json` | Programas do treinador (conteúdo licenciado). Ignore os `*.backup-*`: são planos antigos |

Só para renovar o app bastam Xcode, `xcodegen` e o `Local.xcconfig`. O resto é para desenvolver.

Também é preciso entrar no `gh` (`gh auth login`, com o escopo `project` para mover os cards).

## 3. Ambiente

- Node 24 (`.nvmrc`). Se não for o padrão: `source ~/.nvm/nvm.sh && nvm use 24`.
- Postgres local na porta **5442**; os testes usam `hts_test`.
- Simulador: iPhone 17 Pro Max, só no runtime iOS 26.5 (`xcodebuild -downloadPlatform iOS -buildVersion 26.5`, cerca de 8,5 GB).
- No aparelho, o app fala com a produção (`https://api.hardtosubmit.com`); no simulador, com `localhost:8787`.
- Capturas no simulador sem login: abra com `-HTSSeedDemo YES` e os argumentos listados no README.

## 4. Estado em 2026-12-17

- **Visual novo** (PR #238, ADR 0043): minimalista, escuro com azul como cor principal (ADR 0047), arredondado, fonte e navegação do sistema. Siga `docs/design/app-design-system.md`. Tokens do app em `app-tokens.json`; `tokens.json` é só da marca; o site usa `app-tokens.json` (ADR 0044).
- **Ícone**: ensō azul (`docs/design/app-icon.svg`). O site ainda usa o ícone antigo.
- **Temporadas** (ADR 0042): só a Jiu-Jitsu, sem tela de troca.
- **Arcos**: "Novembro e Dezembro" foi removido da produção; "Janeiro" é o atual, com início em 2026-12-21.
- **Sem conferência visual** no estilo novo: detalhe de treino no Diário, detalhe de hábito, recorte da foto. A janela de subida de nível (ADR 0048) foi vista só por screenshot no simulador: falta ver a animação, Reduzir Movimento e VoiceOver no aparelho.
- **Garmin**: o pedido do programa Starter (só Activity API) foi enviado em 2026-10-31. Confirme com o Leo se a aprovação saiu. Se o uso de dados do app mudar, a política de privacidade e as respostas ao Garmin mudam junto.
- **Backlog aberto**: nada pendente das revisões. Próxima ADR: 0049.

## 5. Produção: cuidados

- Nunca rode `db:seed` contra a produção para importar treinos: ele regrava nome, e-mail e senha da conta. Use um script temporário que chame só `importStarterPlan` e apague depois.
- Nunca rode `db:reset` em produção.
- Escreva em produção só com pedido explícito do Leo, e simule antes: uma transação que confere as contagens e desfaz.
- Exclusão é lógica e precisa chegar ao app: atualize `deleted_at`, `updated_at` e `server_updated_at` na linha e nos filhos (arco, pausas, treinos-modelo, blocos, prescrições). Tire também do `starter-plan.json`, ou o próximo import traz de volta.
- **Armadilha:** o SQLite aceita um só arco `current` por atleta, e a sincronização não garante a ordem das linhas. Trocar o arco atual direto no banco pode travar a sincronização do iPhone. Remova ou encerre o arco no servidor e deixe o app promover o próximo: ele faz isso ao abrir a Home e envia na sincronização seguinte. Se não aparecer no servidor, feche e abra o app.
- Sequência, XP, nível e títulos são calculados dos registros; não há coluna para editar. Uma pausa de arco protege a sequência da semana.

## 6. Como o Leo trabalha

- Responda em pt-BR, com textos curtos.
- Commits em inglês com gitmoji, **sem linha de co-autor de IA**.
- Backlog: pode implementar, testar, fazer squash merge com CI verde e seguir. Pule `blocked`. Achados viram issue nova.
- O que depende de teste no iPhone fica em PR rascunho até o ok dele.
- O job iOS do GitHub só roda na `main` e costuma levar de 12 a 18 minutos. Rode `make ios-test` antes do merge.
