# Terminal de Ponto — Flutter (Android)

Terminal autônomo de registro de ponto, offline-first. Guia: `../Relatorio_Implementacao_Claude_Terminal_Flutter_v1_0.pdf`. Planejamento: [docs/fase-0-diagnostico.md](docs/fase-0-diagnostico.md). Contrato proposto com o backend: [docs/contrato-terminal-v1.md](docs/contrato-terminal-v1.md).

> **Incremento atual: T1 — ativação e saúde do terminal (v0.2.0).** O tablet se ativa com o código gerado no portal (Terminais → Novo terminal), guarda a chave no Android Keystore, aparece Online no portal e manda heartbeat a cada 5 min. **Ainda não registra ponto** (incremento T2): a tela avisa isso. Sem biometria e sem modo quiosque.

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

Telas reais do app com dados fictícios, sem banco, Keystore nem API (não existem na web). Escolha a tela, o tamanho (celular em pé, celular deitado, tablet) e o tema; na ativação, o código `K7QM-3XPA` passa e qualquer outro dá "código inválido". A pasta `web/` existe só para essa prévia: o terminal continua sendo um app Android.

## Release (APK assinado)

```bash
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
```

A assinatura usa `~/.ponto-terminal/key.properties` + `ponto-terminal-release.jks` (fora do repositório; ou o caminho em `PONTO_KEY_PROPERTIES`). **Sem essa chave o build de release falha** — de propósito, para nunca sair release assinada com a chave de depuração.

> ⚠️ **Guarde uma cópia da pasta `~/.ponto-terminal` num cofre.** Perder a chave impede atualizar o app nos tablets: seria preciso desinstalar (o que apaga as marcações guardadas no aparelho) e ativar de novo.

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
flutter test                     # 53 testes; rodam no Windows, sem Android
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
| | `IdentificationEvidence` com `modelVersion: mock-not-secure-0` nos testes | Biometria, vivacidade (Fase 3) |
| | Tela de boot técnica em `main.dart` | Protótipo da interface pública (Fase 3) |
| | | Lock de instância por processo no Android |
| | | Migração interrompida: só existe a v1; teste entra junto com a v2 |
