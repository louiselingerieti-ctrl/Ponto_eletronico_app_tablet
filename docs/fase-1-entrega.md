# Fase 1: fundação e persistência real (entrega de 09/11/2026)

Escopo: guia §26. Ambiente: Windows 10, Flutter 3.47.9 / Dart 3.13.7. **Sem Android SDK**: nada foi compilado nem executado em Android.

## Critérios de aceite do guia

| Critério | Situação | Evidência |
|---|---|---|
| Reiniciar o processo não perde eventos | Real, testado no host | `test/integration/process_crash_test.dart` (processo filho morto durante gravações), `boot_test.dart` |
| Falha de commit não mostra sucesso | Real, testado | `register_punch_test.dart`: falha → `PunchNotSaved`, nada gravado |
| Banco cifrado e recuperação de chave testados | Real no host (SQLite3MultipleCiphers) | `storage_test.dart`: chave perdida, chave errada, banco sumido → bloqueio, arquivo preservado |
| Domínio não depende de Flutter/SQL/HTTP | Real, teste estático | `test/architecture/layering_test.dart` |

## O que existe

- Registro transacional: sequência, evento imutável com hash encadeado e pendência `PENDING` numa única transação (`DriftLocalEventStore`).
- Gatilhos SQLite: evento só de inclusão, pendência nunca apagada, `ACKED` final, sequência só avança.
- Fila: lote com posse recuperável, `IN_FLIGHT` órfão volta a `PENDING` na inicialização, ACK prevalece sobre um retry atrasado, rejeição vai para revisão sem tocar o payload.
- Inicialização na ordem do guia: lock de instância → chave → banco → migração → recuperação → verificação do livro e do provisionamento → captura liberada.
- Relógio: qualidade `TRUSTED / DRIFT_SUSPECTED / UNCERTAIN` a partir de civil + `elapsedRealtime` + `BOOT_COUNT`. Canal Android em `MainActivity.kt` (`br.com.ponto.terminal/clock`); se falhar, a leitura sai `UNCERTAIN` com um incidente, sem bloquear a marcação.
- Segredos: `flutter_secure_storage` com `resetOnError: false` (o padrão do plugin apagaria a chave em caso de erro).
- Backup Android desligado (`allowBackup=false`, `data_extraction_rules`).

## Real, simulado e pendente

| Item | Estado |
|---|---|
| SQLite cifrado, transações, gatilhos, fila | Real; testado só no host Windows |
| Canal de relógio Android (Kotlin) | **Escrito, não compilado.** Lado Dart testado com canal simulado |
| Keystore protegido por hardware | **Pendente de homologação** no tablet |
| Biometria, câmera, UI pública | Não iniciados (Fase 3, exige protótipo aprovado) |
| Sincronização / roster | Não iniciados (Fase 2) |
| Referência de relógio confiável | Tabela e store prontos; ninguém grava ainda (virá da hora do servidor na Fase 2). Até lá toda marcação sai `UNCERTAIN` |

## Testes executados

`flutter analyze`: sem problemas. `flutter test`: **59 passaram, 0 falharam** (09/11/2026). O aviso do Drift sobre "múltiplas instâncias" vem de um teste que abre de propósito um segundo banco, em outro arquivo.

## Migrações

`schemaVersion = 1`. Qualquer `onUpgrade` lança erro até existir migração explícita com teste de migração interrompida.

## Riscos e limitações

- Nada validado em Android: o sqlite3mc no NDK, o canal de relógio, o `flutter_secure_storage` e o comportamento sob kill do Android.
- O lock de instância usa lock de arquivo. No Android (fcntl) ele vale por processo; o teste do host cobre só o Windows.
- Disco cheio está coberto pela classificação de erro, não por um ensaio de disco realmente cheio.

## Próximo passo

1. Instalar Android SDK command-line tools + JDK 17/21 e rodar `flutter build apk --debug` e os testes num emulador.
2. Fase 2: `SyncGateway` simulado com cenários, ACK por evento, roster versionado com ativação atômica, testes de escopo A/B e tenants.
