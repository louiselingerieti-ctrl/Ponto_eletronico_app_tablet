# Contrato Terminal ↔ Backend — v1 (proposta)

Status: **rascunho para conciliar com `../BACKEND`**. Nenhuma rota existe ainda. Segue as convenções do backend: prefixo `/v1`, erro `{ "error": { code, message, details?, requestId } }`, `x-request-id`, paginação `?limit&cursor` → `{ items, page: { nextCursor } }`. Rotas finais vão para o OpenAPI do backend.

Princípios:

- O servidor resolve o escopo pela **credencial do dispositivo**. `tenantId`/`companyId` enviados pelo terminal são apenas conferidos, nunca usados como autorização.
- Conta humana (Better Auth) não autentica o coletor.
- Template biométrico só trafega nas rotas de roster; nunca em eventos, ACKs ou logs.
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

### `GET /v1/device/roster/manifest?sinceRevision=<n|omitido>`

```json
{
  "tenantId": "uuid", "deviceId": "uuid", "scopeRevision": 3,
  "rosterRevision": 42, "baseRevision": 40,
  "mode": "DELTA | SNAPSHOT",
  "issuedAt": "...", "offlineValidUntil": "... | null",
  "model": { "version": "string", "templateFormat": "string" },
  "itemCount": 5, "pageCount": 1,
  "itemsSha256": "hex (sobre itens canônicos em ordem)",
  "signature": "opcional: JWS do manifesto, se o modelo de ameaça exigir"
}
```

`SNAPSHOT` quando `sinceRevision` é omitido, inválido ou antigo demais. `410 REVISION_TOO_OLD` força snapshot.

### `GET /v1/device/roster/items?rosterRevision=42&cursor=...&limit=...`

```json
{
  "items": [
    {
      "op": "UPSERT",
      "credentialId": "uuid", "version": 7,
      "personId": "uuid", "employmentLinkId": "uuid", "companyId": "uuid",
      "displayName": "Primeiro nome + inicial",
      "template": "base64 (cifrado em trânsito por TLS)"
    },
    { "op": "REVOKE", "credentialId": "uuid", "version": 8 }
  ],
  "page": { "nextCursor": "string | null" }
}
```

O servidor aplica o mesmo escopo da credencial no SQL e no objeto biométrico: pedir um `credentialId` conhecido mas fora do escopo retorna `404`. Se usar URL temporária de Storage, ela expira e não é logada.

App: grava páginas em staging; ativa somente após a última página, contagem e hash conferidos, tenant/dispositivo/companhias batendo e modelo compatível. Item de companhia fora de `companyIds` invalida o pacote inteiro.

### `POST /v1/device/roster/applied`

`{ "rosterRevision": 42, "itemsSha256": "...", "appliedAt": "..." }` → `204`. Enviado só depois da troca atômica local.

## 4. Eventos

### `POST /v1/device-events/batch`

Lote limitado (proposta: até 100 eventos ou 256 KB).

```json
{
  "events": [
    {
      "eventId": "uuid v4",
      "contractVersion": 1,
      "tenantId": "uuid", "companyId": "uuid", "establishmentId": "uuid",
      "personId": "uuid", "employmentLinkId": "uuid",
      "deviceId": "uuid", "deviceSequence": 1234,
      "occurredAt": "2026-11-09T11:02:33.120-03:00",
      "utcOffsetMinutes": -180, "timeZone": "America/Sao_Paulo",
      "clock": {
        "quality": "TRUSTED | DRIFT_SUSPECTED | UNCERTAIN",
        "elapsedRealtimeMs": 123456789, "bootCount": 17,
        "lastTrustedSyncAt": "... | null"
      },
      "sourceType": "BIOMETRIC_1N | BIOMETRIC_1_1 | SUPERVISED_CONTINGENCY",
      "identification": { "score": 0.0, "threshold": 0.0, "modelVersion": "string", "liveness": "PASSED | NOT_EVALUATED" },
      "authorizationSnapshot": { "scopeRevision": 3, "rosterRevision": 42, "credentialVersion": 7 },
      "prevEventSha256": "hex | null"
    }
  ]
}
```

Integridade (implementado na Fase 1): o terminal envia o payload **canônico** (chaves ordenadas, sem espaços) exatamente como gravado, mais `payloadSha256 = sha256(payload)` fora dele. `prevEventSha256` fica dentro do payload, formando uma cadeia por dispositivo. O servidor deve verificar o hash sobre os bytes recebidos, sem re-serializar.

Resposta `200` sempre por item:

```json
{ "results": [ { "eventId": "uuid", "status": "ACCEPTED | DUPLICATE | CONFLICT | REJECTED", "code": "string?", "serverReceivedAt": "..." } ] }
```

| Resultado | Estado local |
|---|---|
| `ACCEPTED`, `DUPLICATE` (mesmo eventId e mesmo hash) | `ACKED` |
| `CONFLICT` (mesmo eventId, hash diferente) | `REJECTED_REVIEW` + incidente |
| `REJECTED` (permanente: escopo, vínculo inválido…) | `REJECTED_REVIEW`, payload intocado |
| Rede, timeout, `429`, `5xx` | volta a `PENDING`, backoff com jitter |
| `401`/`403` | pausa envio, incidente, nada apagado |
| `400` no lote inteiro | `REJECTED_REVIEW` para o lote + incidente (bug de contrato) |

O servidor confirma cada eventId só após commit. Evento de dispositivo cujo escopo foi revogado antes do envio segue para recuperação supervisionada no servidor, nunca é reatribuído pelo app.

## 5. Saúde

### `POST /v1/device/health`

`{ "appVersion", "rosterRevision", "pendingCount", "oldestPendingAt", "clockQuality", "freeDiskMb", "lastIncidentCodes": [] }` → `204`. Sem dado pessoal.

## 6. Pontos a conciliar com o backend

1. Token curto assinado vs. assinatura por requisição (mTLS descartado por complexidade de MDM, a reavaliar).
2. Onde vivem `person`/`employment_link` no backend (planejados para a Fase 2 de lá).
3. Formato do template e do hash canônico (depende do SDK).
4. Limites de lote e de página.
5. Assinatura do manifesto: necessária se o TLS puder ser interceptado (proxy corporativo).
