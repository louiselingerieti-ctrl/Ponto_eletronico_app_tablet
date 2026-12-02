# Contrato Terminal ↔ Backend — v1 (proposta)

Status: **rascunho para conciliar com `../BACKEND`**. Nenhuma rota existe ainda. Segue as convenções do backend: prefixo `/v1`, erro `{ "error": { code, message, details?, requestId } }`, `x-request-id`, paginação `?limit&cursor` → `{ items, page: { nextCursor } }`. Rotas finais vão para o OpenAPI do backend.

Princípios:

- O servidor resolve o escopo pela **credencial do dispositivo**. `tenantId`/`companyId` enviados pelo terminal são apenas conferidos, nunca usados como autorização.
- Conta humana (Better Auth) não autentica o coletor.
- Template biométrico só trafega em `GET /v1/device/roster/items` (servidor → terminal); o terminal nunca envia template. Nunca em eventos, ACKs ou logs.
- `contractVersion` (inteiro) acompanha toda requisição no header `X-Contract-Version: 1`.

## 1. Identidade do dispositivo

Proposta (decisão aberta com o backend):

1. Na ativação, o app gera um par de chaves **ECDSA P-256 no Android Keystore** (não exportável, validar suporte de hardware) e envia a chave pública.
2. Para chamar a API, o app obtém um **token de acesso curto** (ex.: 10 min) assinando um desafio com a chave privada (`POST /v1/devices/token`).
3. Rotação de chave não altera o escopo; escopo só muda por ação administrativa no servidor.

### `POST /v1/devices/activate` (público, limitado por taxa)

```json
{
  "activationCode": "string (uso único, expira; tentativas limitadas)",
  "devicePublicKey": { "kty": "EC", "crv": "P-256", "x": "...", "y": "..." },
  "keyAttestation": ["base64 cert chain (opcional, se suportado)"],
  "appVersion": "1.0.0+1",
  "platform": { "os": "android", "sdkInt": 34, "model": "string" }
}
```

`201` → `{ "deviceId": "uuid", "tenantId": "uuid", "scopeRevision": 1 }`. Erros: `400`, `404 ACTIVATION_CODE_INVALID` (mesma resposta para expirado/inexistente/usado), `429`.

### `POST /v1/devices/token`

`{ "deviceId", "challenge"?, "signedAssertion": "JWS ES256 {iss: deviceId, aud, iat, exp, jti}" }` → `{ "accessToken", "expiresIn" }`. `jti` não pode ser reutilizado. `401 DEVICE_REVOKED` interrompe tudo e gera incidente local.

## 2. Configuração

### `GET /v1/device/config` (token do dispositivo)

```json
{
  "deviceId": "uuid",
  "tenantId": "uuid",
  "establishmentId": "uuid",
  "companyIds": ["uuid"],
  "scopeRevision": 3,
  "status": "ACTIVE | SUSPENDED",
  "offlinePolicy": { "rosterMaxAgeHours": null, "warnAfterHours": null },
  "serverTime": "2026-11-09T14:00:00.000Z"
}
```

`offlinePolicy` fica `null` até o responsável decidir; o app trata `null` como “sem prazo definido” e exibe aviso administrativo, sem inventar número. `companyIds` com mais de um item só por associação administrativa explícita.

## 3. Roster biométrico

Fonte única: **contrato facial v1** (seção 2), combinado com o backend em 01/12/2026. Implementado no app v0.3.0 (`lib/features/face`). Template: `templateFormat = "f32le-128-l2"` (128 float32 little-endian = 512 bytes, norma 1, base64 padrão), `modelVersion = "sface-2021dec-fp32"`. O template é gerado no servidor a partir da foto enviada pelo RH e só trafega em `GET /v1/device/roster/items`, do servidor para o terminal (desde o v0.3.1 não há rota de cadastro no terminal).

### `GET /v1/device/roster/manifest?sinceRevision=<n>`

```json
{ "rosterRevision": 43, "baseRevision": 40, "mode": "DELTA | SNAPSHOT", "itemCount": 3, "scopeRevision": 2,
  "model": { "version": "sface-2021dec-fp32", "templateFormat": "f32le-128-l2" }, "issuedAt": "..." }
```

- `sinceRevision` omitido (o app omite quando a revisão aplicada é 0) → `SNAPSHOT` (`baseRevision` 0, só `UPSERT` de ativos). Com `sinceRevision` → `DELTA` (`UPSERT` e `REVOKE`).
- `scopeRevision` diferente do gravado com a base local → o app **descarta a base na hora** (ninguém do escopo antigo reconhece aqui), registra `ROSTER_SCOPE_CHANGED` e pede `SNAPSHOT`.

### `GET /v1/device/roster/items?sinceRevision=<n>&rosterRevision=<m>&cursor=<c>&limit=100`

```json
{ "items": [
    { "op": "UPSERT", "revision": 41, "credentialId": "uuid", "version": 2, "personId": "uuid",
      "employmentLinkId": "uuid", "companyId": "uuid", "displayName": "Maria S.",
      "modelVersion": "sface-2021dec-fp32", "template": "base64" },
    { "op": "REVOKE", "revision": 42, "credentialId": "uuid", "version": 1 } ],
  "page": { "nextCursor": "string | null" } }
```

### `POST /v1/device/roster/applied` → `200 { "rosterRevision": n }` (o app aceita qualquer 2xx)

`{ "rosterRevision": 43 }`, só depois da troca local inteira. Se falhar, a rodada seguinte repete (o app guarda a última revisão informada).

### O que o app faz (a cada 5 min e logo depois de ativar)

1. manifest (`sinceRevision` = revisão aplicada); confere modelo, formato, modo e `baseRevision`;
2. páginas de items → tabela de **staging** (`face_roster_staging`, banco cifrado), conferindo em cada item: revisão em `(since, rosterRevision]` e em ordem, `modelVersion`, companhia dentro de `companyIds` do terminal, template decodificável (512 bytes, sem NaN, norma 1 ± 0,01);
3. total do staging = `itemCount`;
4. **troca atômica numa transação**: confere que a revisão aplicada não mudou; `SNAPSHOT` apaga e regrava a base; `DELTA` aplica em ordem (`UPSERT` não volta para versão mais velha; `REVOKE` apaga a versão informada e as anteriores); grava `rosterRevision` e `scopeRevision` aplicados; esvazia o staging;
5. `POST applied`.

Qualquer item inválido (inclusive **um único** `modelVersion` diferente) invalida o pacote inteiro: a base anterior fica, o staging é esvaziado, incidente `ROSTER_PACKAGE_INVALID` (detalhe = motivo técnico, nunca o template). Queda de rede no meio: base anterior intacta.

### Cadastro do rosto: pela foto, no servidor (desde o app v0.3.1)

O rosto **não é mais cadastrado no tablet**. O RH envia a foto do funcionário no portal; o **servidor** gera o template (`sface-2021dec-fp32`, `f32le-128-l2`) a partir da foto e o publica no roster do estabelecimento. O tablet só recebe esses rostos pelo roster acima (manifest → items → applied), sem nenhuma mudança no roster.

As rotas de cadastro presencial `POST /v1/device/enrollments/claim` e `POST /v1/device/enrollments/{id}/complete` foram **removidas** do servidor (respondem `404`) e do app: não há mais código de cadastro, tela de cadastro nem envio de template pelo terminal. O terminal nunca envia template.

Sem rostos no roster, a tela de ponto diz que ninguém tem rosto cadastrado ainda e que o RH cadastra pela foto do funcionário no portal.

## 4. Eventos

### `POST /v1/device-events/batch`

Até 100 eventos e 256 KB por requisição no servidor; o app manda **até 50** por lote, a cada 30 s (e logo depois de um ponto), com o token do terminal.

```json
{ "events": [ { "payload": "<JSON canônico do evento, como TEXTO, exatamente como gravado>",
                "payloadSha256": "hex minúsculo de sha256(UTF-8 do payload)" } ] }
```

O servidor confere o hash sobre o **texto recebido** e só depois lê os campos. Payload (chaves ordenadas, sem espaços; `lib/features/punch/domain/punch_event.dart`):

```json
{ "authorizationSnapshot": { "credentialVersion": 2, "rosterRevision": 43, "scopeRevision": 1 },
  "clock": { "bootCount": 17, "lastTrustedSyncAt": "... | null", "monotonicMs": 123456789,
             "quality": "TRUSTED | DRIFT_SUSPECTED | UNCERTAIN" },
  "companyId": "uuid", "contractVersion": 1, "deviceId": "uuid", "deviceSequence": 1234,
  "employmentLinkId": "uuid", "establishmentId": "uuid", "eventId": "uuid v4",
  "identification": { "liveness": "PASSED", "modelVersion": "sface-2021dec-fp32", "score": 0.71, "threshold": 0.5 },
  "occurredAt": "2026-12-01T08:02:33.120-03:00", "personId": "uuid", "prevEventSha256": "hex | null",
  "sourceType": "BIOMETRIC_1N", "tenantId": "uuid", "timeZoneName": "America/Sao_Paulo", "utcOffsetMinutes": -180 }
```

`timeZoneName` e `clock.monotonicMs` substituem `timeZone` e `clock.elapsedRealtimeMs` da proposta antiga. O tablet não envia entrada/saída: o servidor decide pela alternância do dia. Horário oficial = `occurredAt`. `prevEventSha256` fica dentro do payload (cadeia por dispositivo).

Resposta `200`, um item por evento, na **mesma ordem**:

```json
{ "results": [ { "index": 0, "eventId": "uuid | null", "status": "ACCEPTED | DUPLICATE | CONFLICT | REJECTED",
                 "code": "string | null", "serverReceivedAt": "...",
                 "punch": { "id": "uuid", "kind": "entry | exit", "workDate": "2026-12-01" } } ] }
```

| Resultado | Estado local (`SendPendingEvents`) |
|---|---|
| `ACCEPTED`, `DUPLICATE` | `ACKED` (`serverStatus` guardado) |
| `CONFLICT` (`event_conflict`, `sequence_conflict`) | `REJECTED_REVIEW` + incidente `EVENT_CONFLICT` |
| `REJECTED` (`payload_hash_mismatch`, `scope_mismatch`, `liveness_required`, `employment_link_unknown`, `punch_too_soon`…) | `REJECTED_REVIEW`, payload intocado, incidente `EVENT_REJECTED` |
| Rede, timeout, `429`, `5xx`, resposta fora do contrato (ordem, contagem ou `eventId` diferente) | volta a `PENDING`, backoff com jitter (`Retry-After` respeitado) |
| `401`/`403` | volta a `PENDING`, envio pausado 5 min, incidente `EVENT_UPLOAD_UNAUTHORIZED`; suspenso/revogado muda a tela na hora |
| `400` no lote inteiro | `REJECTED_REVIEW` para o lote + incidente `EVENT_BATCH_REJECTED` (bug de contrato) |

Nada é apagado: o livro é só de acréscimo (gatilhos SQLite) e `ACKED` é final.

## 5. Saúde

### `POST /v1/device/health`

`{ "appVersion", "rosterRevision", "pendingCount", "oldestPendingAt", "clockQuality", "freeDiskMb", "lastIncidentCodes": [] }` → `204`. Sem dado pessoal.

## 6. Pontos a conciliar com o backend

1. Token curto assinado vs. assinatura por requisição (mTLS descartado por complexidade de MDM, a reavaliar).
2. Onde vivem `person`/`employment_link` no backend (planejados para a Fase 2 de lá).
3. Formato do template e do hash canônico (depende do SDK).
4. Limites de lote e de página.
5. Assinatura do manifesto: necessária se o TLS puder ser interceptado (proxy corporativo).
