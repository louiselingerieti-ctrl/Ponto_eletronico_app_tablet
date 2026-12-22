# Terminal de Ponto — Flutter (Android e navegador)

Terminal autônomo de registro de ponto, offline-first. Guia: `../Relatorio_Implementacao_Claude_Terminal_Flutter_v1_0.pdf`. Planejamento: [docs/fase-0-diagnostico.md](docs/fase-0-diagnostico.md). Contrato proposto com o backend: [docs/contrato-terminal-v1.md](docs/contrato-terminal-v1.md).

> **Incremento atual: T2 — reconhecimento facial e registro de ponto (v0.3.1).** Depois de ativado (T1), a tela principal é a câmera frontal: a pessoa olha, vira o rosto para um lado e volta (prova de vida), o tablet compara com os rostos guardados **no próprio aparelho** (1:N) e grava o ponto no livro local; os pontos vão para o servidor em lotes. **Desde a v0.3.1 o rosto não é cadastrado no tablet:** o RH envia a foto do funcionário no portal, o servidor gera o vetor do rosto e o tablet só o recebe pelo roster. Sem modo quiosque. **Piloto em 1 tablet:** o limiar 0,50 ainda não foi medido com pessoas reais.

## Reconhecimento facial e ponto (T2)

Contrato: [docs/contrato-terminal-v1.md](docs/contrato-terminal-v1.md), seções 3 e 4 (resumo do contrato facial v1 combinado com o backend).

| Peça | Onde | Nota |
|---|---|---|
| Motor | `packages/face_engine` | YuNet 2023mar (detecção, MIT) + SFace 2021dec fp32 (vetor de 128 números, Apache-2.0) no ONNX Runtime Android (MIT). Sem nuvem, sem licença paga, sem ML Kit/Firebase/telemetria |
| Câmera | `lib/app/ui/face_camera.dart` | `camera` 0.12.2 (CameraX), quadros NV21 só em memória; usada só no ponto |
| Constantes | `FacePolicy` (`lib/features/face/domain/face_policy.dart`) | limiar 0,50, margem 0,05, antirrepetição 60 s, roster a cada 5 min, `sface-2021dec-fp32` / `f32le-128-l2` |
| Ponto | `RecognizeAndPunch` | qualidade (`QualityRules`) → virar o rosto (`LivenessCheck`) → vetor → `Gallery` + `Identification.decide` → `RegisterPunch` (`BIOMETRIC_1N`, `identification`, `authorizationSnapshot`). Mesma pessoa em < 60 s não grava de novo |
| Cadastro | portal + servidor (fora do app) | o RH envia a foto do funcionário no portal; o servidor gera o template e o publica no roster. O app não tem tela, código nem rota de cadastro (`/v1/device/enrollments/*` foi removido) |
| Roster | `RosterSync` + `DriftRosterStore` | manifest → páginas no staging → troca atômica numa transação → POST applied. Modelo diferente invalida o pacote; `scopeRevision` mudou = descarta e pede SNAPSHOT |
| Envio | `SendPendingEvents` | a cada 30 s, lotes de até 50, `POST /v1/device-events/batch` com o payload canônico como texto; resultado aplicado conforme a tabela do contrato |
| Banco | schema v2 (`face_roster`, `face_roster_staging`, `face_roster_state`) | migração v1 → v2 idempotente; o banco continua cifrado (sqlite3mc) |

Telas (`lib/app/ui/`):

- **Ponto** (`PunchScreen`): câmera à esquerda com a instrução por cima; à direita marca, conexão, relógio, data, terminal e o resultado — "Ponto registrado — Maria S. — 08:02", "Ponto já registrado — …" (repetição) ou "Não reconhecido. Tente de novo ou procure o RH." Sem roster: "Ninguém tem rosto cadastrado ainda", explicando que o RH cadastra pela foto do funcionário no portal. No celular, câmera em cima e informações embaixo.

Privacidade: nenhuma imagem é gravada em disco nem enviada; o tablet nunca envia vetor de rosto (só recebe os do roster); incidentes e logs levam só códigos técnicos (nunca template, imagem ou nome). Os templates do roster ficam no banco cifrado.

Modelos: os `.onnx` (~39 MB) **não** estão no git. Antes do primeiro build:

```bash
bash tools/fetch_models.sh       # baixa YuNet + SFace fp32 para assets/models/ e confere o SHA-256
```

As licenças (`assets/models/*-LICENSE.txt`) estão no git.

## Ativação e conexão (T1)

| Peça | Onde | Nota |
|---|---|---|
| Chave do terminal | Android Keystore (`MainActivity.kt`, canal `device_key`) | EC P-256, só assinatura, não exportável; tenta StrongBox e cai para o TEE. `hardwareBacked=false` vira incidente |
| Prova de posse | `DeviceAssertion` (JWS ES256) | assinada com a **hora do servidor** estimada (header `Date`): tablet com relógio errado ainda funciona |
| API | `HttpDeviceApi` (`dart:io`) | só HTTPS; HTTP apenas para `10.0.2.2`/`localhost` em desenvolvimento |
| Ciclo | `TerminalSession` | ativar → token de 10 min → configuração → heartbeat; suspenso e escopo desativado voltam sozinhos; **revogado é final** (para de chamar a API) |
| Telas | `lib/app/ui/` | protótipo aprovado (`prototipos/`, fora do git); sem menu administrativo |

Endereço da API: produção por padrão (`https://api-ponto.margemshop.com.br`). Em desenvolvimento, `--dart-define=PONTO_API_BASE_URL=http://10.0.2.2:3000` (emulador → backend local).

Ensaio de ponta a ponta contra um backend **local** (pulado sem as variáveis):

```bash
PONTO_E2E_API=http://127.0.0.1:3000 PONTO_E2E_EMAIL=admin@exemplo.local PONTO_E2E_PASSWORD=... flutter test test/e2e
```

## Prévia das telas no navegador

```bash
flutter run -d chrome --target lib/preview/preview_main.dart --no-web-resources-cdn
```

Telas reais do app com dados fictícios, sem banco, Keystore nem API (não existem na web). Escolha a tela, o tamanho (celular em pé, celular deitado, tablet) e o tema; na ativação, o código `K7QM-3XPA` passa e qualquer outro dá "código inválido". A mesma pasta `web/` serve à versão web do terminal (abaixo).

## Versão web (navegador)

O mesmo app roda num endereço do navegador, hospedado na Railway, sem instalar APK. O código é um só: as peças de plataforma (banco, chave, câmera, trava de instância, tela acesa) têm uma versão Android e uma versão web, escolhidas na compilação (`lib/app/platform/`, arquivos `*_io.dart` / `*_web.dart`). O APK continua igual.

Na web, nesta primeira entrega:

- **ativação** pelo código do portal (chave P-256 do WebCrypto, não exportável, guardada no navegador); no portal, o aparelho aparece como "Navegador · Chrome 131";
- **ponto por código + foto**, com a mesma regra de um rosto no quadro (só o detector YuNet roda no navegador, pelo onnxruntime-web);
- **fila sem internet**, PIN das Configurações, tela sempre acesa e **uma aba só** (a segunda aba abre em manutenção);
- **"Instalar app"** na faixa do topo, só no computador (Chrome/Edge) e depois de ativado: abre a instalação do próprio navegador e o terminal ganha ícone e janela próprios; some depois de instalado. O Chrome só libera depois de um clique e uns 30 s na página. Mesmo instalado, precisa de internet para abrir;
- **sem reconhecimento facial** (a opção de rosto não aparece; o modelo SFace nem vai para o site) e **sem "Atualizar"** (cada publicação já vale ao recarregar a página).

Limitações aceitas:

- limpar os dados do navegador apaga a ativação e as batidas ainda não enviadas; o terminal precisa ser ativado de novo;
- o banco no navegador não é cifrado como o do tablet;
- **não use janela anônima**: o Chrome não deixa o site saber que é anônima, então o terminal abre, mas fechar a janela apaga a ativação e as batidas ainda não enviadas (o terminal só bloqueia quando o navegador não tem armazenamento nenhum);
- a página precisa de internet para abrir: sem internet, uma batida feita com a página já aberta fica na fila, mas recarregar ou abrir a página sem internet não funciona;
- iPad/iPhone (Safari): dados de site sem uso por 7 dias são apagados, a menos que o site esteja na tela inicial;
- o navegador não avisa mudança de hora do aparelho: a batida leva a hora do PC, conferida contra a do servidor (diferença acima de 30 s ou página recarregada sem contato = relógio "Incerto");
- **quem mexe no PC vê o que o terminal vê**: no F12 do navegador aparecem o token do terminal e a lista de nomes e códigos (os rostos não: o servidor não manda o vetor para aparelho web). Com o token, alguém poderia mandar batidas em nome do terminal até ele vencer. Nos PCs do terminal, bloquear as ferramentas de desenvolvedor do Chrome (política `DeveloperToolsAvailability` = 2) e deixar só o terminal aberto; as batidas da web aparecem no portal com o aparelho "Navegador";
- a chave fica no navegador, não no chip do aparelho (o servidor registra `hardwareBacked: false`).

Build e teste locais:

```bash
bash tools/fetch_models.sh && bash tools/fetch_web_assets.sh --selftest
flutter build web --release --no-web-resources-cdn --dart-define=PONTO_API_BASE_URL=http://localhost:3100
# autoteste das peças web em navegador de verdade (Chrome e WebKit), pelo Playwright do portal:
flutter build web -t test_web/selftest_main.dart --no-web-resources-cdn -o build/selftest
PLAYWRIGHT_FROM=<pasta do portal> node tools/web_selftest.mjs build/selftest
```

Publicação: o `railway.json` manda a Railway construir pelo `Dockerfile.web` (Flutter 3.47.9 clonado na tag e conferido pelo commit; arquivos de fora conferidos por SHA-256) e servir `build/web` com o Caddy (`deploy/Caddyfile`: CSP só com o próprio site e a API, câmera e tela acesa liberadas só para o site, isolamento COOP/COEP). O backend precisa do endereço do site em `DEVICE_WEB_ORIGINS`.

## Release (APK assinado)

```bash
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
```

A assinatura usa `~/.ponto-terminal/key.properties` + `ponto-terminal-release.jks` (fora do repositório; ou o caminho em `PONTO_KEY_PROPERTIES`). **Sem essa chave o build de release falha** — de propósito, para nunca sair release assinada com a chave de depuração.

> ⚠️ **Guarde uma cópia da pasta `~/.ponto-terminal` num cofre.** Perder a chave impede atualizar o app nos tablets: seria preciso desinstalar (o que apaga as marcações guardadas no aparelho) e ativar de novo.

### Atualização automática nos tablets (desde a 0.5.4)

O tablet confere a release **oficial** (Latest) deste repositório ao abrir e a cada 6 h. Pré-release é ignorada. Se a release tiver o anexo `update.json` com `versionCode` maior que o instalado, o tablet baixa o APK em segundo plano, confere tamanho e SHA-256 e mostra **"Atualizar"** na faixa do topo. A pessoa toca, o Android pergunta "Instalar?" e ela confirma (na primeira vez o Android pede para permitir "instalar apps desconhecidos" para o app). A ativação e os pontos guardados continuam.

Para publicar uma versão para todos os tablets:

1. Subir `version:` no `pubspec.yaml` **e** `appVersion` em `lib/app/composition_root.dart` (há teste que confere).
2. `flutter build apk --release` e conferir o certificado (`apksigner verify --print-certs`, SHA-256 `05bc…7a82`).
3. Anexar à release o APK (um só) e o `.sha256`.
4. Publicar como **Latest** (oficial). Para testar antes num tablet só, publicar como pré-release e instalar à mão.

O `update.json` é gerado sozinho: ao publicar a release oficial (ou ao trocar uma pré-release para oficial), o workflow **update.json da release** (`.github/workflows/update-json.yml`) lê do APK anexado o pacote, a versão e o certificado, confere com o `.sha256` e anexa:

```json
{"versionCode": 26, "versionName": "0.5.6", "apk": "terminal-de-ponto-v0.5.6.apk", "sha256": "<sha256 do APK>", "sizeBytes": 205772513}
```

Ele não anexa nada (e falha, para aparecer no Actions) se o APK for de outro app, não tiver a assinatura oficial, a tag não for da versão do APK ou houver mais de um APK. Sem `update.json` a release não é oferecida aos tablets. Para uma release já publicada: Actions → **update.json da release** → Run workflow, com a tag.

Reinstalar o app apaga a chave do Keystore: o tablet volta para "Ativar este tablet", e o RH precisa revogar o terminal antigo e cadastrar outro.

## Versões fixadas (09/11/2026)

| Item | Versão | Nota |
|---|---|---|
| Flutter / Dart | 3.47.9 / 3.13.7 | stable |
| drift / drift_dev | 2.35.4 / 2.35.3 | |
| sqlite3 | 3.9.1 | `source: sqlite3mc` no `pubspec.yaml` |
| SQLite / SQLite3 Multiple Ciphers | 3.54.0 / 2.6.1 | cifra padrão ChaCha20-Poly1305 (verificado em teste) |
| flutter_secure_storage | 11.2.0 | `resetOnError: false` (o padrão apagaria a chave em erro) |
| uuid / crypto / path_provider | 4.6.0 / 3.0.8 / 2.1.6 | |
| build_runner | 2.17.1 | |

## Como rodar

```bash
flutter pub get
dart run build_runner build      # gera lib/infrastructure/database/app_database.g.dart
flutter analyze
flutter test                     # 170 testes; rodam no Windows, sem Android
(cd packages/face_engine && flutter test)   # motor facial: decodificação do YuNet, alinhamento, prova de vida
```

Para rodar no celular/tablet: falta instalar Android SDK command-line tools e uma JDK 17/21 (o Java 26 desta máquina não é suportado pelo Gradle). Ainda não foi feito.

## Estrutura

```
lib/
  app/composition_root.dart     boot: lock → chave → banco → migração → startup
  shared/kernel/                JSON canônico
  infrastructure/database/      schema Drift, gatilhos de imutabilidade, abertura cifrada, lock
  features/
    punch/          domínio do evento selado; RegisterPunch; LocalEventStore (Drift)
    sync/           estados e backoff; SyncQueue (Drift)
    provisioning/   escopo do dispositivo; ProvisioningStore; DeviceCredentialStore
    device_health/  relógio e qualidade; incidentes; TerminalStartup
    face/           roster (staging + troca atômica), reconhecimento 1:N + ponto
packages/face_engine/  motor facial (YuNet + SFace no ONNX Runtime; núcleo puro em core.dart)
test/
  domain/           regras puras
  integration/      SQLite cifrado real em disco, processo morto à força
  architecture/     domain/application não importam Flutter/Drift/Dio/IO
  support/          fixtures sintéticas, gravador do teste de queda
```

## Garantias implementadas e como são verificadas

| Garantia | Mecanismo | Teste |
|---|---|---|
| Sucesso só após commit | `RegisterPunch` retorna `PunchRecordedLocally` apenas depois da transação | `register_punch_test` |
| Sequência + evento + pendência atômicos | uma transação Drift; `synchronous=FULL` em WAL | falha injetada no meio da transação |
| Disco cheio não mostra sucesso | erro classificado como `diskFull`; livro íntegro | `max_page_count` real |
| Processo morto não perde commits | — | `process_crash_test`: 3 rodadas, `taskkill /F` |
| Eventos imutáveis | gatilhos SQLite bloqueiam UPDATE/DELETE; ACKED é final | `register_punch_test`, `startup_and_queue_test` |
| Adulteração detectável | hash SHA-256 do payload canônico + encadeamento | `startup_and_queue_test` |
| Sequência contínua | `inspectLedger` no boot; bloqueia captura se quebrada | `startup_and_queue_test` |
| Banco cifrado | SQLite3MultipleCiphers, chave aleatória de 256 bits | cabeçalho e conteúdo ilegíveis; chave errada recusada |
| Chave perdida não recria base | tabela de decisão em `terminal_storage.dart` | `storage_test`, `boot_test` |
| IN_FLIGHT recuperável | lease + recuperação total no boot | `startup_and_queue_test` |
| Escopo de companhia/tenant | `DeviceProvisioning.authorizes` | `register_punch_test` |
| Instância única | lock exclusivo de arquivo | `storage_test`, `boot_test` (Windows) |
| Sem backup do Android | `allowBackup=false` + `data_extraction_rules.xml` | não testado (sem Android) |

## Real, simulado e pendente

| Real (testado no host) | Simulado / provisório | Pendente de homologação |
|---|---|---|
| Persistência cifrada, transação, fila, livro, boot | Provisionamento sintético nos testes | Keystore protegido por hardware no tablet |
| | `DartClockSignalSource`: sem `elapsedRealtime`/boot count → toda marcação sai `UNCERTAIN` | Canal Android de relógio |
| Roster, envio de eventos, antirrepetição, template f32le, migração v1→v2 (com interrupção) | Vetores de rosto sintéticos nos testes (nenhum rosto real) | Câmera, YuNet/SFace e prova de vida no tablet real; limiar 0,50 sem medição |
| | Servidor falso (HTTP local) nos testes do adaptador | Ensaio de ponta a ponta das rotas faciais com o backend novo |
| | | Lock de instância por processo no Android |
