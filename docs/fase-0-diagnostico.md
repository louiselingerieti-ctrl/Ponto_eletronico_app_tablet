# Terminal Flutter — Fase 0: diagnóstico, arquitetura e plano

Data: 09/11/2026. Base: `Relatorio_Implementacao_Claude_Terminal_Flutter_v1_0.pdf` (guia), `Relatorio_Central_Sistema_de_Ponto_v1_1.pdf`, backend em `../BACKEND` (incremento 1).

> Documento de planejamento. Nada aqui afirma compatibilidade de pacote, desempenho biométrico ou proteção já implementada.

## 1. Evidências encontradas

| Item | Situação em 09/11/2026 | Consequência |
|---|---|---|
| `APP_TABLET/` | Vazio. Sem repositório git, sem código | Projeto novo; nada a preservar ou migrar |
| Flutter / Dart | **Não instalados** (fora do PATH e nos caminhos usuais) | Fase 1 bloqueada até instalar e fixar a versão |
| Android SDK / adb | Não encontrados; `ANDROID_HOME` vazio | Sem build Android nem testes em dispositivo |
| JDK | Java 26.0.2 | O Gradle do Android exige uma JDK suportada (17/21 historicamente). Verificar e instalar a JDK que a versão do AGP adotada aceitar |
| Tablet, câmera, MDM | Não informados | Itens da Fase 3; não bloqueiam domínio e persistência |
| SDK facial / vivacidade | Não escolhido | PoC obrigatória (Fase 3) |
| Backend | NestJS hexagonal, identidade humana + tenancy. `tenants`, `companies`, `establishments` com `uuid`. **Nenhuma rota de dispositivo**; o legado autentica tablets como usuários `kiosk` (achado S5 do backend) | Contrato do terminal é proposta a conciliar; desenvolvimento contra `SyncGateway` simulado |
| Volume (legado) | 4 empresas, 41 fichas ativas, 5 contas `kiosk`, 0 `authorized_devices` | Coerente com ~40 pessoas por terminal; não prova precisão |

## 2. Arquitetura

Hexagonal por funcionalidade. Domínio em Dart puro. Riverpod só na borda (composição e estado de tela).

```
lib/
  main.dart                      inicialização -> composition root
  app/composition_root.dart      liga portas a adaptadores (real ou simulado)
  shared/kernel/                 Result/erros, ids, relógio abstrato
  features/
    provisioning/                ativação, configuração autorizada, identidade do dispositivo
    roster/                      manifesto, deltas, staging, ativação atômica, revogação
    punch/                       máquina de atendimento, registro transacional, sequência
    sync/                        fila de envio, ACK por evento, backoff
    device_health/               relógio, disco, incidentes, estado/saúde
    <feature>/
      domain/                    entidades, value objects, regras (sem Flutter/Drift/Dio)
      application/ports/         interfaces
      application/use_cases/
      adapters/inbound/          widgets, ciclo de vida
      adapters/outbound/         drift, http, camera, sdk, android
test/                            unidade + integração com SQLite real
integration_test/                fluxo no dispositivo/emulador
tool/fake_server/                SyncGateway simulado reproduzível (cenários por seed)
```

Regras: widgets não gravam SQL nem decidem escopo de companhia; nenhuma marcação vive só em memória, preferences ou Riverpod; o domínio não importa `flutter`, `riverpod`, `drift` ou `dio` (verificado por teste de import).

### Portas (só as que terão uso na Fase 1–2)

| Porta | Responsabilidade | Adaptador Fase 1–2 | Adaptador final |
|---|---|---|---|
| `LocalEventStore` | Transação única: aloca sequência, grava evento imutável + pendência de envio | Drift (SQLite cifrado) | idem |
| `SyncQueue` | Seleciona lote, marca IN_FLIGHT recuperável, aplica ACK/rejeição | Drift | idem |
| `AuthorizedRosterStore` | Revisão ativa, staging, troca atômica, tombstones | Drift | idem |
| `SyncGateway` | Configuração, manifesto/itens, ACK de revisão, lote de eventos, saúde | **Simulado** (cenários) | Dio → NestJS |
| `DeviceCredentialStore` | Chave do dispositivo, chave do banco, token curto | Em memória **só em teste**; armazenamento seguro em dev | Android Keystore (validar hardware) |
| `ClockMonitor` | Relógio civil, offset, `elapsedRealtime`/boot, qualidade | Fake controlável | Canal Android |
| `BiometricMatcher` / `LivenessChecker` | Identificação 1:N ou 1:1 + vivacidade | **Simulado, rotulado como não seguro** | SDK escolhido na PoC |
| `ReceiptProvider` | Comprovante | Adiado: depende da modalidade validada | a definir |

## 3. Modelo local (Drift)

- `device_provisioning`: tenantId, deviceId, companyIds autorizados, establishmentId, scopeRevision, contractVersion, status (`ACTIVE`, `SUSPENDED`, `REPROVISIONING`).
- `roster_revision`: revisão ativa, cursor, issuedAt, offlineValidUntil, modelVersion, templateFormat, contagem, hash.
- `roster_credential` (ativo) e `roster_staging` (download em andamento): credentialId, personId, employmentLinkId, companyId, version, nome curto de exibição, template cifrado. Sem campos de RH.
- `roster_tombstone`: credentialId + versão revogada (impede reintrodução por delta antigo).
- `device_sequence`: próximo número; só avança dentro da transação do evento.
- `punch_event` (imutável, só INSERT): campos da seção 6 do guia + snapshot de `scopeRevision`/`rosterRevision`/`modelVersion`/limiar usados.
- `event_sync`: eventId, estado `PENDING | IN_FLIGHT | ACKED | REJECTED_REVIEW`, tentativas, próxima tentativa, lease de IN_FLIGHT, motivo, ack do servidor.
- `clock_reference`: última referência confiável (servidor ou NTP), elapsedRealtime e bootCount associados.
- `incident`: tipo, momento, detalhe sem dado pessoal.

Limpeza: só `ACKED` após prazo de retenção a decidir; `PENDING`, `IN_FLIGHT` e `REJECTED_REVIEW` nunca são apagados automaticamente.

## 4. Fluxos críticos

**Registro**: `IDENTIFICAÇÃO → VALIDAÇÃO DE VÍNCULO → PERSISTÊNCIA`: uma transação Drift grava `device_sequence++`, `punch_event` e `event_sync(PENDING)`. A UI só mostra “Marcação registrada neste terminal” após o commit. Falha (disco, chave, constraint) → tela de manutenção, incidente, nenhum sucesso exibido.

**Inicialização**: abrir chave → abrir banco → migrar → `IN_FLIGHT` com lease vencida volta a `PENDING` → verificar provisionamento e validade da base → liberar captura. Chave ausente com banco existente → **bloqueio e recuperação controlada**, nunca recriar a base em silêncio. Lock de instância única (arquivo + SQLite `BEGIN IMMEDIATE`).

**Base biométrica**: manifesto → itens paginados para staging → verificar tenant/dispositivo/escopo, contagem, hash, compatibilidade de modelo → troca em uma transação (ativo ← staging, aplica tombstones) → só então `POST` da revisão aplicada. Captura em andamento lê a revisão anterior.

**Envio**: lote limitado de `PENDING` + tentativas vencidas → `IN_FLIGHT` com lease → POST com timeout → ACK por eventId. Rede caiu / 5xx / 429: backoff exponencial com jitter. 401/403: pausa o envio, incidente, nada é apagado. Rejeição permanente: `REJECTED_REVIEW`, payload intocado.

## 5. Ameaças (entrada pública + offline)

| Ameaça | Controle no app | Fora do app / residual |
|---|---|---|
| Foto, tela ou vídeo diante da câmera | Vivacidade validada na PoC; limiares registrados | Não há vivacidade perfeita; medir taxa |
| Pessoa de outra companhia aparece no roster | Só aplica pacote do próprio tenant/dispositivo/escopo; confere companyId de cada item | Garantia principal é o filtro no servidor |
| Saída do quiosque / acesso a configurações | Nenhuma rota administrativa na UI pública | Lock Task + MDM (Fase 3) |
| Roubo do tablet | Banco cifrado, chave no Keystore, minimização (template, não foto) | Aparelho desbloqueado/comprometido ainda expõe dados em execução |
| Relógio adulterado | Monotônico + boot count; marca qualidade `UNCERTAIN` | Não corrige o horário; servidor analisa |
| Replay/duplicação de eventos | eventId UUID + sequência; servidor idempotente | — |
| Delta antigo reintroduz revogado | Tombstones + cursor | — |
| Vazamento em log | Logger com lista de bloqueio: template, imagem, token, chave, payload | Revisar em teste |
| Credencial vazada usada fora do tablet | Chave privada gerada no aparelho, prova de posse | Depende do backend implementar |
| Revogação do tablet offline | Nenhuma | Sem revogação instantânea offline; documentado |

## 6. Plano de testes (Fase 1–2)

| Área | Casos | Como |
|---|---|---|
| Persistência | commit falho não exibe sucesso; kill do processo antes/depois do commit; reinício preserva eventos; migração interrompida; disco cheio simulado; perda de chave bloqueia | SQLite real via `sqlite3` nativo no host + processo filho morto em teste |
| Sequência | contínua, sem lacunas sob concorrência; detecção de descontinuidade | testes de integração |
| Fila | IN_FLIGHT órfão recupera; ACK perdido → reenvio idempotente; lote parcial; 401 pausa sem apagar | fake gateway com cenários |
| Escopo | pacote de outro tenant/dispositivo; item de outra companhia; snapshot incompleto; hash errado; delta antigo pós-revogação; revisão obsoleta; modelo incompatível | fake gateway |
| Reprovisionamento | evento antigo nunca recebe companyId/tenant/dispositivo novo | integração |
| Arquitetura | `domain/` não importa Flutter/Drift/Dio/Riverpod | teste estático de imports |
| Logs | nenhum template/token nos logs de teste | captura do logger |

Biometria, câmera, Lock Task, fraude e latência ficam na Fase 3 com o tablet real.

## 7. Decisões abertas

Resolvidas em 09/11/2026: Flutter 3.47.9 instalado; git inicializado; executor cifrado = SQLite3MultipleCiphers via `package:sqlite3` 3.9.1 (`source: sqlite3mc`), validado em teste no host.

Ainda pendente para rodar em aparelho: Android SDK command-line tools + JDK 17/21.

Bloqueiam fases posteriores (não invento valores):

| Decisão | Responsável | Fase |
|---|---|---|
| Modelo do tablet, versão Android, RAM, câmera | Negócio/TI | 3 |
| MDM / Android Enterprise / DPC | TI | 3 |
| ~~Executor SQLite cifrado~~ decidido: SQLite3MultipleCiphers. Falta validar Keystore por hardware no tablet | Técnico | 1/3 |
| SDK facial e vivacidade, licença | Técnico + negócio (PoC) | 3 |
| 1:N puro ou 1:1 com código/crachá + biometria | Negócio, após PoC | 3 |
| **Validade offline da base** (prazo, aviso de atraso) | **Responsável do negócio** | 2 |
| Política para vínculo revogado com eventos pendentes | Negócio/jurídico | 2 |
| Comprovante e modalidade regulatória | Jurídico | 3–4 |
| Retenção de `ACKED` e incidentes | Negócio/LGPD | 2 |
| Metas de precisão (FAR/FRR) e tempo | Negócio | 3 |
| Contingência supervisionada (quem autoriza, como) | Negócio | 3 |
| Mecanismo de credencial do dispositivo (ver contrato) | Backend + terminal | 2 |

## 8. Próximos passos

1. ~~**Fase 1**~~ entregue no host em 09/11/2026: ver [fase-1-entrega.md](fase-1-entrega.md). Falta build/ensaio em Android.
2. **Fase 2**: fake gateway com cenários, sync, roster versionado, testes de escopo A/B e tenants.
3. Levar o [contrato v1](contrato-terminal-v1.md) ao backend para conciliar rotas e schemas no OpenAPI.
