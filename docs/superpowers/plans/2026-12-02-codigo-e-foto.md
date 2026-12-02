# Ponto por código + foto — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** quem não tem rosto ativo no estabelecimento bate o ponto no tablet digitando um código de 6 dígitos (definido pelo RH no portal) e tirando uma foto na hora. O ponto vale imediatamente, e RH, admin ou gestor conferem depois.

**Architecture:**
- **Backend:** guarda o código por vínculo com histórico. Um gatilho SQL mantém "autorizações de código" por estabelecimento, que entram na mesma revisão do roster de rostos e só valem enquanto não houver rosto ativo.
- **Tablet (0.5.0):** recebe os itens `UPSERT_CODE`/`REVOKE_CODE` pedindo `features=codes` e confere o código offline. Grava o evento `CODE_WITH_PHOTO` com o sha256 da foto e envia a foto depois que o servidor aceita o evento.
- **Portal:** seção do código na ficha e conferência na lista de pontos.

**Tech Stack:**
- Backend: NestJS, Postgres (RLS), jest com embedded-postgres.
- Portal: Vue 3, vitest.
- Tablet: Flutter, drift + sqlite3mc, plugin `face_engine` (Kotlin).

**Spec:** `docs/superpowers/specs/2026-12-02-codigo-e-foto-design.md` (repo do tablet).

**Repos e branches (`feat/codigo-foto` a partir de `origin/main`):**
- backend: `C:\Users\Micro\Desktop\worktrees\backend-facial`
- portal: `C:\Users\Micro\Desktop\worktrees\portal-facial`
- tablet: `C:\Users\Micro\Desktop\worktrees\tablet-facial`

## Global Constraints
- Código: exatamente 6 dígitos (`^[0-9]{6}$`), único entre os **ativos** do tenant. Repetido → 409 `terminal_code_taken`, com a mensagem "Esse código já é de outro colaborador".
- O código só vale no tablet enquanto o vínculo está ativo e **não tem rosto ativo** naquele estabelecimento.
- `sourceType` novo: `CODE_WITH_PHOTO`. A `identification` dele é `{ "method": "CODE", "photoSha256": "<64 hex>" }`, e o `authorizationSnapshot` é `{ codeId, codeVersion, rosterRevision, scopeRevision }`.
- O ponto por código entra **confirmado**. Valem a alternância, a trava de 5 min (`TERMINAL_MIN_GAP_SECONDS`) e o horário do tablet como oficial.
- Foto: JPEG de até **200 000 bytes** (limite de `app.punch_selfies`), lado maior de cerca de 640 px, qualidade 70, com rosto detectado.
- Fotos, conferência e "Pontos por código" ficam com `tenant_owner`, `tenant_admin`, `hr` e `manager`, no escopo de leitura de vínculos de cada um. Definir, ver e remover o código fica só com quem gerencia vínculos (`WORKFORCE_MANAGE_ROLES`).
- Tablet: 5 códigos errados seguidos → botão bloqueado por **2 min**. Textos exatos:
  - `Bater com código`
  - `Código não encontrado`
  - `Você é <Nome>?`
  - `Não deu para ver seu rosto, tente de novo`
  - `Muitas tentativas. Tente de novo em 2 minutos.`
- Tablet versão `0.5.0+11` (pubspec e `appVersion`).
- Código, foto e hash nunca aparecem em log, erro, incidente, auditoria ou saída de teste.
- Commits com autor `louiselingerieti-ctrl <286069247+louiselingerieti-ctrl@users.noreply.github.com>` e a linha `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Ajustes ao desenho (feitos no plano)
- **Onde a foto fica:** a foto da batida vai para a tabela `app.punch_selfies`, a mesma das selfies do app, e não para uma tabela nova cifrada. Isso reaproveita o `SelfieDialog` do portal e mantém um só lugar para a evidência do ponto.
  - Por isso o limite é **200 KB**, o da tabela, e não 300 KB.
  - Custo: a foto fica protegida só pela cifra do banco (Supabase), como as selfies do app.
- **Quem vê a foto:** para ponto por código, a foto fica com quem lê vínculos (inclui gestor no escopo). A selfie do app continua com a regra antiga, sem o gestor.
- **Tablets antigos:** a 0.5.0 diz que entende códigos pela query `features=codes`, em vez do servidor comparar `appVersion`.

## Review Focus
- **Vínculo ganha rosto depois de ter código:** `REVOKE_CODE` no próximo delta, e o tablet passa a mostrar "Código não encontrado". Rosto revogado com código ativo → `UPSERT_CODE` volta. Teste no Task B1.
- **Tablet 0.4.x (sem `features=codes`):** não recebe nenhum item de código, e a sincronização de rostos continua. Teste no Task B3.
- **Ponto offline com código já trocado no servidor:** é aceito se a versão estava ativa em `occurredAt` ou foi revogada numa revisão maior que o `rosterRevision` do evento. Senão, `code_unknown`. Teste no Task B4.
- **Foto chega antes do evento, ou nunca chega:** foto de evento desconhecido → 404 e o tablet tenta de novo depois. Sem foto, a lista mostra "aguardando foto". Testes nos Tasks B4 e B5.
- **Reinício do tablet entre gravar o ponto e enviar a foto:** a foto continua na tabela local e sobe no próximo ciclo. Teste no Task T4.

---

### Task B1: Migração 0023 — códigos, autorizações por estabelecimento e evidência do terminal

**Files:**
- Create: `migrations/0023_terminal_codes.sql`
- Test: `test/integration/terminal-codes-migration.int-spec.ts`

**Interfaces — produces:**
- **`app.terminal_codes`:** colunas `id`, `tenant_id`, `company_id`, `employment_link_id`, `person_id`, `version int ≥ 1`, `code_ciphertext bytea`, `code_iv bytea(12)`, `key_id text`, `code_hmac text (64 hex)`, `salt text (32 hex)`, `code_sha256 text (64 hex)`, `status 'active'|'revoked'`, `revision bigint default nextval('app.face_roster_seq')`, `created_by`, `created_at`, `revoked_at`, `revoked_by`.
  - Índices únicos parciais: `(tenant_id, employment_link_id) where active` e `(tenant_id, code_hmac) where active`.
  - Linha revogada não muda (gatilho, como em `face_credentials`). A revogação grava `revision` nova.
- **`app.terminal_code_grants`:** colunas `id`, `tenant_id`, `company_id`, `establishment_id`, `employment_link_id`, `person_id`, `code_id`, `code_version`, `salt`, `code_sha256`, `status`, `revision bigint default nextval('app.face_roster_seq')`, `revoked_at`. Único ativo por `(tenant_id, establishment_id, employment_link_id)`.
- **`app.sync_terminal_code_grants(p_tenant uuid, p_link uuid)`** (security definer):
  - deixa ativa exatamente uma grant por estabelecimento do vínculo (o principal mais os de `app.employment_link_establishments`, só os ativos) quando: o código está ativo, o vínculo está ativo e não há `face_credentials` ativa ali;
  - revoga as demais;
  - segura `pg_advisory_xact_lock(hashtextextended('ponto:roster:'||est,0))`, em ordem de id.
- **Gatilhos `after` que chamam a função:**
  - insert/update em `app.terminal_codes` e `app.face_credentials`;
  - update de `status`/`establishment_id` em `app.employment_links`;
  - insert/delete em `app.employment_link_establishments`.
- **`app.time_punches`:** colunas novas `identification_method text check in ('face','code')` (null fora do terminal), `review_status text check in ('pending','ok','not_the_person')`, `reviewed_by`, `reviewed_at`, `review_note (≤500)`.
- **`app.punch_selfies`:** `created_by` passa a aceitar null; coluna nova `device_id uuid` com check `(created_by is null) <> (device_id is null)`. Policy de insert para sessão de terminal: `app.current_device_id() = device_id` e o ponto é do mesmo dispositivo.
- **RLS:**
  - `terminal_codes`: só conta humana do tenant;
  - `terminal_code_grants`: conta humana do tenant ou terminal do mesmo estabelecimento (`app.current_device_establishment_id()`).
- **Grants mínimos ao `ponto_runtime`:** insert/update nas colunas usadas, sem delete.

- [ ] **Step 1: testes que falham** em `terminal-codes-migration.int-spec.ts` (setup copiado de `terminal-punches-migration.int-spec.ts`):
  - `'código ativo sem rosto → uma grant ativa por estabelecimento do vínculo'`: principal + 1 extra → 2 grants ativas, com `code_version`/`code_sha256` iguais aos do código.
  - `'rosto ativo no estabelecimento → a grant de lá é revogada; rosto revogado → grant nova com revisão maior'`.
  - `'trocar o código → grant antiga revogada e nova com code_version 2; remover → todas revogadas'`.
  - `'vínculo encerrado → grants revogadas'` e `'tirar o local extra → grant de lá revogada'`.
  - `'dois códigos ativos iguais no tenant → 23505; igual em outro tenant → ok'`.
  - `'terminal só lê as grants do próprio estabelecimento; não lê terminal_codes'`.
  - `'selfie do terminal: insert com device_id do próprio dispositivo ok; de outro dispositivo → negado'`.
- [ ] **Step 2:** `npm run build && node --experimental-vm-modules node_modules/jest/bin/jest.js --runInBand --selectProjects integration --testPathPatterns terminal-codes-migration --forceExit` → FALHA (tabela inexistente).
- [ ] **Step 3:** escrever a migração.
- [ ] **Step 4:** mesmo comando → PASSA. `npm test` inteiro passa, a menos de `tls-ca-startup` (Windows EBUSY, já registrado).
- [ ] **Step 5:** commit `feat(ponto): códigos do terminal e autorizações por estabelecimento (0023)`.

### Task B2: Código na ficha — definir, gerar, ver e remover

**Files:**
- Create:
  - `src/modules/faces/application/use-cases/terminal-code-administration.ts`
  - `src/modules/faces/adapters/outbound/postgres/pg-terminal-code.repository.ts`
  - `src/modules/faces/application/ports/terminal-code.repository.ts`
  - `src/modules/faces/domain/terminal-code.ts`
- Modify:
  - `face.controller.ts` (controller novo `v1/employment-links/:employmentLinkId/terminal-code`)
  - `face.contracts.ts`
  - `faces.module.ts`
- Test: `test/integration/terminal-codes.int-spec.ts`

**Interfaces — produces:**
- `GET` → `{ code: string | null, version: number | null, active: boolean, hasFace: boolean, updatedAt }`. `hasFace` é true quando existe rosto ativo em algum estabelecimento do vínculo.
- `PUT` com `{ code: '123456' }` ou `{ generate: true }` → mesma forma do GET, com o código.
- `DELETE` → 204.
- Só para `WORKFORCE_MANAGE_ROLES` com escopo da empresa. Gestor → 403.
- Sem `FACE_TEMPLATE_KEY` → 503 `face_key_not_configured`.
- Auditoria: `terminal_code.set` com `{ version, generated }` e `terminal_code.removed`, sem o valor.
- Em `domain/terminal-code.ts`:
  - `TERMINAL_CODE_PATTERN = /^[0-9]{6}$/`
  - `codeHmac(key, tenantId, code)` = HMAC-SHA256 hex de `tenantId + ':' + code`, com chave derivada de `FACE_TEMPLATE_KEY` por HKDF, info `ponto:terminal-code`
  - `codeSha256(salt, code)` = sha256 hex de `salt + code`
  - `randomCode()` = 6 dígitos por `crypto.randomInt`, com até 20 tentativas contra repetido
- Cifra do código: `TemplateCipher.seal` com AAD `terminalCodeAad(tenantId, codeId)` = `ponto:terminal-code:v1:<tenant>:<id>`.

- [ ] **Step 1: testes que falham:**
  - `'RH define 6 dígitos → GET devolve o código; auditoria sem o valor'`: confere que o JSON da auditoria não contém o código.
  - `'gerar aleatório → 6 dígitos, diferente dos ativos'`.
  - `'código de outro colaborador → 409 terminal_code_taken'`.
  - `'formato inválido (5 dígitos, letras) → 400'`.
  - `'trocar → version 2; remover → GET code null'`.
  - `'gestor → 403; outro tenant → 404'`.
  - `'sem chave → 503'`.
- [ ] **Step 2:** `npm run build && node --experimental-vm-modules node_modules/jest/bin/jest.js --runInBand --selectProjects integration --testPathPatterns "terminal-codes\\." --forceExit` → FALHA (404).
- [ ] **Step 3:** implementar. Trocar = revogar a versão ativa e inserir a `version+1` na mesma transação. O gatilho da B1 cuida das grants.
- [ ] **Step 4:** PASSA. OpenAPI: se houver teste de snapshot do contrato, atualizar.
- [ ] **Step 5:** commit `feat(faces): código do terminal na ficha do vínculo`.

### Task B3: Roster com itens de código (só para quem pede)

**Files:**
- Modify:
  - `face-terminal.ts` (tipos `RosterItem`)
  - `pg-face.repository.ts` (`rosterRevision`, `countRosterItems`, `rosterItems`)
  - `face.contracts.ts`
  - `face.controller.ts`
- Test: `test/integration/faces-terminal.int-spec.ts` (bloco novo `'códigos no roster'`)

**Interfaces — produces:**
- Query `features` (string opcional, lista separada por vírgula) em `GET /v1/device/roster/manifest` e `/items`. Com `codes`, a contagem e os itens incluem as grants do estabelecimento; sem `codes`, nada de código. `rosterRevision` = maior revisão entre rostos e grants.
- Itens novos:
  - `{ op: 'UPSERT_CODE', revision, codeId, version, personId, employmentLinkId, companyId, displayName, salt, codeSha256 }`. `codeId` é o `code_id` (id da versão em `terminal_codes`), e `version` é a `code_version`.
  - `{ op: 'REVOKE_CODE', revision, codeId, version }`.
  - Os itens são intercalados com os de rosto, por `revision`.
- `displayName` usa `displayNameOf`, como o rosto.

- [ ] **Step 1: testes que falham:**
  - `'com features=codes: vínculo sem foto com código → UPSERT_CODE com salt e codeSha256; sem features → nenhum item de código'`.
  - `'RH coloca a foto → delta traz UPSERT (rosto) e REVOKE_CODE'`.
  - `'snapshot só traz ativos; itemCount bate com os itens'`.
- [ ] **Step 2:** `--testPathPatterns faces-terminal` → FALHA.
- [ ] **Step 3:** implementar (`union all` ordenado por revisão; mesma paginação por `after`).
- [ ] **Step 4:** PASSA (testes antigos de roster intactos).
- [ ] **Step 5:** commit `feat(faces): roster do terminal com códigos para quem pede features=codes`.

### Task B4: Ingestão de `CODE_WITH_PHOTO` e envio da foto

**Files:**
- Modify:
  - `terminal-punch-ingestion.ts`
  - `pg-punch.repository.ts`
  - `punch.repository.ts`
  - `device-events.controller.ts` (rota `PUT /v1/device-events/:eventId/photo`, corpo binário `image/jpeg`)
- Test: `test/integration/faces-terminal.int-spec.ts` (bloco `'ponto por código'`)

**Interfaces — produces:**
- Aceita `CODE_WITH_PHOTO` quando:
  - `identification.method === 'CODE'` e `photoSha256` tem 64 hex;
  - a versão `(codeId, codeVersion)` existe no tenant para o vínculo do evento;
  - e (estava ativa em `occurredAt`) **ou** (`revoked_revision` > `authorizationSnapshot.rosterRevision`).
  - Senão: `REJECTED code_unknown`.
- O ponto é gravado com `source='terminal'`, `identification_method='code'`, `review_status='pending'`. Rosto continua com `identification_method='face'` e `review_status` null.
- `PUT …/photo`:
  - só para a sessão do terminal dono do evento;
  - evento desconhecido ou recusado → 404 `event_not_found`;
  - sha256 diferente de `photoSha256` → 422 `photo_hash_mismatch`;
  - mais de 200 000 bytes → 413;
  - não é JPEG (magic `FF D8 FF`) → 415;
  - repetido com o mesmo hash → 204; com hash diferente → 409.
  - Grava em `app.punch_selfies` com `device_id`. Auditoria `time_punch.terminal_photo` com `{ bytes }`.
- Documentar `code_unknown` na descrição dos códigos do controller.

- [ ] **Step 1: testes que falham:**
  - `'código válido → ACCEPTED entry; ponto com identification_method code e review pending'`.
  - `'versão trocada antes do envio, mas a revogação é posterior ao rosterRevision do evento → aceito'`.
  - `'versão revogada antes de occurredAt e antes do rosterRevision → code_unknown'`.
  - `'codeId de outro vínculo → code_unknown'`.
  - `'foto: hash certo → 204 e selfie gravada; repetida → 204; hash errado → 422; evento desconhecido → 404; > 200 kB → 413; outro terminal → 404'`.
  - `'4 min depois de um ponto por rosto → punch_too_soon'`.
- [ ] **Step 2:** `--testPathPatterns faces-terminal` → FALHA.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** PASSA.
- [ ] **Step 5:** commit `feat(ponto): ponto do terminal por código com foto`.

### Task B5: Conferência

**Files:**
- Modify:
  - `punch-administration.ts`
  - `punch.controller.ts`
  - `punch.contracts.ts`
  - `pg-punch.repository.ts`
- Test: `test/integration/punch-review.int-spec.ts`

**Interfaces — produces:**
- `GET /v1/companies/:id/punches` ganha:
  - filtros `method=code` e `review=pending`;
  - campos no item: `identificationMethod: 'face'|'code'|null`, `review: { status, reviewedAt, reviewerName, note } | null`, `hasPhoto: boolean`.
- `GET /v1/punches/:punchId/selfie` também serve a foto do terminal.
  - Para ponto `identification_method='code'`, liberado a `WORKFORCE_READ_ROLES` que enxergam o vínculo (inclui gestor no escopo).
  - Selfie do app: regra antiga intacta.
  - Cada leitura audita `time_punch.photo_viewed`.
- `POST /v1/punches/:punchId/review` com `{ outcome: 'ok'|'not_the_person', note?: string ≤500 }`:
  - mesmos papéis;
  - só para ponto por código;
  - pode conferir sem foto;
  - pode reconferir, e o último vale;
  - auditoria `time_punch.reviewed`.
  - Retorna o item atualizado.

- [ ] **Step 1: testes que falham:**
  - `'lista com method=code&review=pending → só os pendentes por código, com hasPhoto'`.
  - `'gestor do estabelecimento vê a foto (200) e confere; gestor de outro estabelecimento → 404'`.
  - `'funcionário → 403'`.
  - `'conferir ponto por rosto → 409 not_a_code_punch'`.
  - `'conferir sem foto → ok'`.
  - `'selfie do app continua invisível para gestor'`.
- [ ] **Step 2:** `--testPathPatterns punch-review` → FALHA.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** PASSA. `npm test` inteiro passa.
- [ ] **Step 5:** commit `feat(ponto): conferência dos pontos por código`.

### Task P1: Portal — "Código para o terminal" na ficha

**Files:**
- Create: `src/features/employees/components/EmployeeTerminalCodePanel.vue` + `.spec.ts`
- Modify:
  - `src/features/employees/api.ts`
  - o componente que já monta `EmployeeFacePanel` (colocar o painel novo logo abaixo)

**Interfaces — consumes:** rotas da B2.

- [ ] **Step 1: teste que falha**, com a API mockada como em `EmployeeFacePanel.spec.ts`:
  - mostra o código salvo;
  - "Gerar aleatório" chama `PUT {generate:true}` e mostra o novo;
  - salvar 5 dígitos fica desabilitado;
  - 409 mostra "Esse código já é de outro colaborador";
  - "Remover" pede confirmação e chama `DELETE`;
  - `hasFace` mostra "Este colaborador bate pelo rosto; o código só vale enquanto não houver foto";
  - gestor não vê o painel.
- [ ] **Step 2:** `npm test -- EmployeeTerminalCodePanel` → FALHA.
- [ ] **Step 3:** implementar, no visual dos painéis vizinhos.
- [ ] **Step 4:** PASSA. `npm test` e `npm run build` passam.
- [ ] **Step 5:** commit `feat(funcionarios): código para o terminal na ficha`.

### Task P2: Portal — conferência na lista de pontos

**Files:**
- Modify:
  - `src/features/attendance/components/PunchesPanel.vue`
  - `src/features/attendance/punches.ts`
  - `src/features/attendance/api.ts`
  - `SelfieDialog.vue` (reuso)
- Test: `src/features/attendance/punches.spec.ts`

- [ ] **Step 1: teste que falha:**
  - a origem mostra `Terminal — código + foto` para `identificationMethod: 'code'`;
  - status: `Conferência pendente`, `Conferido`, `Não é a pessoa` e `Aguardando foto` (pendente sem `hasPhoto`);
  - o filtro "Pontos por código pendentes" monta `method=code&review=pending`.
- [ ] **Step 2:** `npm test -- punches` → FALHA.
- [ ] **Step 3:** implementar:
  - filtro;
  - coluna de status;
  - na linha, "Ver foto" (abre `SelfieDialog`) e os botões `Conferido` / `Não é a pessoa`, este com nota opcional.
- [ ] **Step 4:** PASSA. `npm test` e `npm run build` passam.
- [ ] **Step 5:** commit `feat(pontos): conferência dos pontos por código + foto`.

### Task T1: face_engine — JPEG a partir do quadro

**Files:**
- Modify:
  - `packages/face_engine/lib/` (API Dart)
  - `packages/face_engine/android/src/main/kotlin/.../FaceEnginePlugin.kt`
- Test: `packages/face_engine/test/` (canal mockado)

**Interfaces — produces:** `Future<Uint8List> FaceEngine.jpegFromFrame(FaceFrame frame, {int maxSide = 640, int quality = 70})`.
- Kotlin: `YuvImage(NV21).compressToJpeg`, depois Bitmap com rotação do quadro, escala para `maxSide` e recompressão.
- Se passar de 200 000 bytes, baixa a qualidade de 10 em 10 até 40. Ainda grande → erro `jpeg_too_large`.

- [ ] **Step 1:** teste Dart do canal: o método `jpegFromFrame` envia bytes, largura, altura, rotação, `maxSide` e `quality`, e devolve `Uint8List`.
- [ ] **Step 2:** `cd packages/face_engine && flutter test` → FALHA.
- [ ] **Step 3:** implementar Dart + Kotlin (`catch Throwable`, como os outros métodos).
- [ ] **Step 4:** PASSA. `flutter analyze` no pacote fica limpo.
- [ ] **Step 5:** commit `feat(face_engine): jpeg a partir do quadro da câmera`.

### Task T2: Tablet — banco v3 e roster de códigos

**Files:**
- Modify:
  - `lib/infrastructure/database/app_database.dart` (schema 3)
  - `lib/features/face/domain/roster.dart`
  - `lib/features/face/application/ports/roster_store.dart`
  - `drift_roster_store.dart`
  - `roster_sync.dart`
  - `lib/features/activation/adapters/outbound/http_device_api.dart` (parse dos ops novos; `features=codes` no manifest e nos itens)
- Test:
  - `test/integration/roster_sync_test.dart` (ou o teste de roster existente)
  - `test/integration/storage_test.dart` (migração 2→3)

**Interfaces — produces:**
- Tabelas `CodeRosterTable` (`codeId` PK, `version`, `personId`, `employmentLinkId`, `companyId`, `displayName`, `salt`, `codeSha256`, `revision`), sua staging, e `PendingPhotosTable` (`eventId` PK, `jpeg` blob, `sha256`, `createdAtMs`).
- Migração 2→3 preserva os dados.
- `CodeEntry` no domínio, mais `UpsertCode` e `RevokeCode` como itens do roster.
- `RosterCache.codeFor(String typed) → CodeEntry?` procura por `sha256(salt+typed)`.

- [ ] **Step 1: testes que falham:**
  - `'snapshot com UPSERT_CODE → codeFor("123456") acha a pessoa; outro código → null'`;
  - `'REVOKE_CODE no delta → codeFor null'`;
  - `'parse de op desconhecido continua erro de contrato'`;
  - `'migração 2→3 mantém eventos e rostos'`;
  - `'pedido do manifest leva features=codes'`.
- [ ] **Step 2:** `flutter test test/integration` → FALHA.
- [ ] **Step 3:** implementar + `dart run build_runner build --delete-conflicting-outputs`.
- [ ] **Step 4:** PASSA.
- [ ] **Step 5:** commit `feat(terminal): roster de códigos (banco v3)`.

### Task T3: Tablet — caso de uso do ponto por código

**Files:**
- Create: `lib/features/face/application/use_cases/code_punch.dart`
- Modify:
  - `lib/features/punch/domain/punch_event.dart` (`sourceType` `codeWithPhoto('CODE_WITH_PHOTO')`; identification/snapshot do código)
  - `register_punch.dart` (candidato por código)
  - `local_event_store.dart` / `drift_local_event_store.dart` (grava a foto em `PendingPhotosTable` na **mesma transação** do evento)
- Test: `test/integration/code_punch_test.dart`

**Interfaces — produces:**
- `CodePunch({roster, registerPunch, provisioning, ledger, now})` com:
  - `CodeLookup lookup(String typed)`, que devolve `Found(CodeEntry)`, `NotFound` ou `Locked(until)`;
  - `Future<RecognitionOutcome> punch(CodeEntry e, Uint8List jpeg)`.
- Tranca: 5 `NotFound` seguidos → `Locked` por 2 min. Um acerto zera.
- A trava de 5 min usa `ledger.punchNear`, como no rosto.
- Evento: `identification = {method: 'CODE', photoSha256}` e `authorizationSnapshot = {codeId, codeVersion, rosterRevision, scopeRevision}`.

- [ ] **Step 1: testes que falham:**
  - `'código certo → evento CODE_WITH_PHOTO com photoSha256 da foto e foto pendente gravada'`;
  - `'5 errados → Locked; 2 min depois libera'`;
  - `'mesma pessoa a menos de 5 min → AlreadyRegistered e nada gravado'`;
  - `'nada de código ou foto no payload além do hash'`.
- [ ] **Step 2:** `flutter test test/integration/code_punch_test.dart` → FALHA.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** PASSA.
- [ ] **Step 5:** commit `feat(terminal): ponto por código com foto (caso de uso)`.

### Task T4: Tablet — envio da foto

**Files:**
- Modify:
  - `send_pending_events.dart` (depois do lote)
  - `events_api.dart` + o adaptador HTTP (`putEventPhoto(token, eventId, jpeg)`)
  - o port/adaptador da fila de fotos
- Test: `test/integration/send_pending_events_test.dart` (ou o existente)

**Interfaces — produces:** `Future<PhotoUploadResult> putEventPhoto(String accessToken, String eventId, Uint8List jpeg)`, com os resultados `ok`, `notFound`, `rejected` e `retryLater`.

- [ ] **Step 1: testes que falham:**
  - `'evento aceito → foto enviada e apagada'`;
  - `'evento recusado → foto apagada sem envio'`;
  - `'falha de rede → foto fica e tenta no próximo ciclo'`;
  - `'404 → fica e tenta depois'`;
  - `'reiniciar (store novo) → foto pendente continua'`.
- [ ] **Step 2:** FALHA.
- [ ] **Step 3:** implementar. Foto 422/413/415/409 → apaga e registra o incidente `PHOTO_REJECTED`, sem os bytes.
- [ ] **Step 4:** PASSA.
- [ ] **Step 5:** commit `feat(terminal): envio da foto do ponto por código`.

### Task T5: Tablet — telas e versão 0.5.0

**Files:**
- Modify:
  - `lib/app/ui/punch_screen.dart` (botão)
  - `lib/app/ui/face_flow.dart` / `face_camera.dart` (modo "captura": guarda o último quadro com rosto)
  - `composition_root.dart`
  - `pubspec.yaml`
- Create: `lib/app/ui/code_flow.dart` (teclado, confirmação, captura)
- Test: `test/ui/code_flow_test.dart`

- [ ] **Step 1: testes de widget que falham:**
  - teclado com 6 dígitos;
  - errado → `Código não encontrado`;
  - 5 errados → `Muitas tentativas. Tente de novo em 2 minutos.`;
  - certo → `Você é Maria S.?`;
  - `Não` volta sem gravar;
  - `Sim` abre a captura;
  - sem rosto → `Não deu para ver seu rosto, tente de novo`;
  - com rosto → `Entrada registrada — Maria S. — HH:mm`.
  - A câmera e o motor são falsos nos testes.
- [ ] **Step 2:** FALHA.
- [ ] **Step 3:** implementar:
  - contagem de 3 s;
  - captura = `jpegFromFrame` do último quadro em que `detect` achou rosto;
  - versão `0.5.0+11`.
- [ ] **Step 4:** `flutter analyze` (app e pacote) limpo. `flutter test` inteiro passa.
- [ ] **Step 5:** commit `feat(terminal): bater com código e foto (v0.5.0)`.

### Task X: Publicação (com autorização do responsável)
- [ ] **Backend:** PR, CI, merge, deploy na Railway e `/health/ready` 200. Antes, entregar o SQL da 0023 para aplicar no Supabase.
- [ ] **Portal:** PR, merge e deploy Hostinger.
- [ ] **Tablet:**
  - `flutter build apk --release`;
  - conferir a assinatura `05:BC:12:88…:38:7A:82` e as classes `ai/onnxruntime`;
  - PR e merge;
  - pré-release `v0.5.0-teste.1` com o APK e o `.sha256`.
