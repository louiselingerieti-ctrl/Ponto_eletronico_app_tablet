# Terminal de ponto no navegador — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** o mesmo app Flutter do terminal passa a gerar também uma versão web (ativação, ponto por código + foto, fila sem internet), publicada na Railway, sem mudar nada no APK do tablet.

**Architecture:** as peças de plataforma ficam atrás de uma interface `TerminalPlatform`. Há duas implementações: `platform_io.dart`, que é o código atual do Android movido sem mudar comportamento, e `platform_web.dart`, a nova. Um import condicional escolhe a certa. O `composition_root` vira neutro, sem `dart:io`. Na web, o motor de rosto ganha um plugin web só de detecção (YuNet no onnxruntime-web) e foto JPEG. O reconhecimento 1:N fica desligado.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13, drift 2.35.4 (WasmDatabase), sqlite3 3.9.1 (sqlite3.wasm), package:web 1.1.1 + dart:js_interop, onnxruntime-web 1.31.1 (a mesma versão do backend), Caddy 2 na Railway; backend NestJS; portal Vue.

**Spec:** `docs/superpowers/specs/2026-12-22-terminal-web-design.md` (neste repositório).

**Repositórios e áreas de trabalho (sempre a partir de `origin/main`):**
- tablet: `C:\Users\Micro\Desktop\worktrees\tablet-terminal-web` (branch `feat/terminal-web`, já criada);
- backend: `git worktree add -b feat/cors-terminal-web C:\Users\Micro\Desktop\worktrees\backend-terminal-web origin/main`;
- portal: `git worktree add -b feat/terminal-navegador C:\Users\Micro\Desktop\worktrees\portal-terminal-web origin/main`.

## Global Constraints

- O APK continua igual em comportamento. Todos os testes atuais passam (`flutter test`). O `flutter build apk --release` sai assinado com o certificado SHA-256 `05bc…7a82`.
- Flutter 3.47.9. Dependências novas com versão fixa, sem `^`, como o resto do `pubspec.yaml`.
- Nada de CDN nem serviço externo no caminho do ponto. canvaskit, onnxruntime-web, sqlite3.wasm, drift_worker.js e os modelos são servidos pelo próprio site (`--no-web-resources-cdn`).
- Na web, `platform.os = "web"`. O modelo é o nome do navegador (ex.: "Chrome 131"), cortado em 120 caracteres.
- Na web nenhum vetor de rosto é guardado: itens `UPSERT` de rosto do roster são descartados.
- O contrato com o backend não muda. A única mudança no backend é o CORS das rotas de dispositivo.
- Textos para o usuário em pt-BR.
- Commits com `git -c user.name=louiselingerieti-ctrl -c user.email=louiselingerieti@gmail.com commit …`, terminando com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- O teste de camadas (`test/architecture/layering_test.dart`) continua valendo. `domain/` e `application/` não importam `package:web`, `dart:js_interop` nem `dart:io`.
- Mudança de tela: mandar foto à dona e esperar o ok antes de abrir PR.

## Review Focus

1. **Navegador sem armazenamento permanente** (aba anônima, Firefox privado): o drift cai para memória. O terminal precisa BLOQUEAR (manutenção), nunca aceitar batidas que somem. Teste na Task 5.
2. **Duas abas do mesmo terminal:** a segunda abre em manutenção `ANOTHER_INSTANCE`, sem mandar a fila em dobro. Teste na Task 5.
3. **Câmera negada ou ausente:** mensagem clara ("Permita o uso da câmera no navegador."). O resto do terminal segue de pé. Teste na Task 7.
4. **Header `Date` escondido pelo CORS:** sem ele, a assinatura usaria a hora do PC, e um PC com hora errada teria o token recusado. Testes nas Tasks 1 e 3.
5. **Recarregar a página com batidas sem enviar:** elas continuam lá e saem quando a internet volta. Teste na Task 5.

---

### Task 1: Backend — CORS para o terminal web

**Files (backend):**
- Create: `src/infrastructure/http/device-cors.ts`, `src/infrastructure/http/device-cors.spec.ts`
- Modify: `src/infrastructure/config/env.schema.ts`, `src/create-app.ts`, `.env.example` (se existir), `src/infrastructure/config/app-config.spec.ts`

**Interfaces:**
- Produces: env `DEVICE_WEB_ORIGINS` (lista CSV opcional, mesmo parser `csvList` de `TRUSTED_ORIGINS`; exige https com `NODE_ENV=production`, como a regra da linha ~201).
- Produces: `export function corsOptionsFor(origin: string | undefined, path: string, cfg: { trusted: readonly string[]; deviceWeb: readonly string[] }): CorsOptions | false`.

Regras: origem em `trusted` → as opções atuais, sem mudança. Origem em `deviceWeb` e caminho começando com `/v1/devices/`, `/v1/device/` ou `/v1/device-events/` → `{ origin: true, credentials: false, methods: ['GET','POST','PUT'], allowedHeaders: ['content-type','authorization','x-contract-version','x-request-id'], exposedHeaders: ['x-request-id','date','retry-after'], maxAge: 7200 }`. Qualquer outro caso → `false`. Na `create-app.ts`, `app.enableCors((req, cb) => cb(null, corsOptionsFor(req.headers.origin, req.path ?? req.url, …)))`. A origem do terminal NÃO entra no `originCheckMiddleware` nem no Better Auth.

- [ ] **Step 1: testes em `device-cors.spec.ts`**
  - `portal continua igual`: origem do portal em `/v1/me` → `credentials: true` e `allowedHeaders` idêntico ao atual.
  - `terminal web nas rotas de dispositivo`: origem do terminal em `/v1/device-events/batch` → `credentials: false`, `allowedHeaders` contém `authorization`, `exposedHeaders` contém `date`.
  - `terminal web fora das rotas de dispositivo`: origem do terminal em `/v1/auth/sign-in/email` e em `/v1/employees` → `false`.
  - `origem desconhecida` → `false`.
  - Em `app-config.spec.ts`: `DEVICE_WEB_ORIGINS` com `http://` em produção dá erro, e ausente vira `[]`.
- [ ] **Step 2:** `npx vitest run src/infrastructure/http/device-cors.spec.ts` (ou o runner do repo). Esperado: FAIL, módulo não existe.
- [ ] **Step 3:** implementar `corsOptionsFor`, o env e a troca em `create-app.ts`.
- [ ] **Step 4:** rodar a suíte inteira do backend (lint + testes, como no CI local da memória "publicar sem CI"). Esperado: tudo verde.
- [ ] **Step 5:** commit `feat(cors): libera as rotas de dispositivo para o terminal web`.

### Task 2: Portal — mostrar "Navegador" em Terminais

**Files (portal):** Modify `src/features/devices/components/DeviceDetailDialog.vue` (linha 38), `src/features/devices/devices.spec.ts`.

- [ ] **Step 1:** teste: `platform: { os: 'web', model: 'Chrome 131', sdk: null }` → texto `Navegador · Chrome 131`. O caso `android` continua `Android (API 34) · Tablet`.
- [ ] **Step 2:** rodar o teste. Esperado: FAIL.
- [ ] **Step 3:** `p.os === 'web' ? 'Navegador' : …` no mesmo `filter(Boolean).join(' · ')`. Se houver lista ou cartão de terminais com o mesmo rótulo, aplicar a mesma regra (grep por `platform.os`).
- [ ] **Step 4:** `npm run test`, `npm run build`. Esperado: verde.
- [ ] **Step 5:** commit `feat(terminais): terminal web aparece como Navegador`.

### Task 3: Tablet — transporte HTTP separado (IO igual, web novo)

**Files:**
- Create: `lib/features/activation/adapters/outbound/device_http_transport.dart` (interface), `…/io_device_http_transport.dart`, `…/web_device_http_transport.dart`
- Modify: `lib/features/activation/adapters/outbound/http_device_api.dart`, `test/integration/http_device_api_test.dart`
- Test: `test/web/web_device_http_transport_test.dart` (`@TestOn('browser')`)

**Interfaces:**
- Produces:
  ```dart
  class TransportResponse { const TransportResponse({required this.status, required this.body, this.date, this.requestId, this.retryAfter}); final int status; final String body; final DateTime? date; final String? requestId, retryAfter; }
  abstract interface class DeviceHttpTransport {
    Future<TransportResponse> send(String method, Uri url, {required Map<String, String> headers, List<int>? body, required Duration timeout});
    void close();
  }
  ```
  Erros de rede viram `DeviceApiFailure(DeviceApiFailureKind.network, code: …)`. IO usa `socket`, `tls`, `timeout` e `http`, como hoje. Web usa `fetch` e `timeout`.
- Produces: `HttpDeviceApi(String baseUrl, {required DeviceHttpTransport transport, Duration timeout})`. Não recebe mais `HttpClient`, para o arquivo não importar `dart:io`.
- `IoDeviceHttpTransport({HttpClient? client})`: o corpo atual de `_call` (abrir, headers, ler, `HttpDate.parse` do `Date`), sem mudar nada.
- `WebDeviceHttpTransport()`: `window.fetch` com `AbortController` no timeout, sem `credentials` (`omit`). Lê `date` com `HttpDate` próprio ou `Date.parse` do JS.

- [ ] **Step 1:** ajustar `http_device_api_test.dart` para `transport: IoDeviceHttpTransport(client: …)`. Os casos atuais continuam iguais. Criar o teste web: servidor falso via `package:http`/`MockClient` não serve para fetch real, então o teste usa um `Blob` URL ou o `spawnHybridUri` do `test` para subir um servidor local. Casos: `date` lido; timeout → `DeviceApiFailure(network, code: 'timeout')`; rede caída → `code: 'fetch'`.
- [ ] **Step 2:** `flutter test test/integration/http_device_api_test.dart` → FAIL (construtor novo). `flutter test --platform chrome test/web/web_device_http_transport_test.dart` → FAIL.
- [ ] **Step 3:** implementar os três arquivos e trocar `_call` para usar `transport.send`.
- [ ] **Step 4:** os dois comandos acima PASS, e `flutter test` inteiro verde.
- [ ] **Step 5:** commit `refactor(api): transporte HTTP separado; transporte web`.

### Task 4: Tablet — `TerminalPlatform` e boot neutro (Android sem mudança)

**Files:**
- Create: `lib/app/platform/terminal_platform.dart`, `lib/app/platform/prefs_store.dart`, `lib/app/platform/platform_io.dart`, `lib/app/platform/platform_web.dart` (nesta task: só `throw UnsupportedError` nos membros que a Task 5/6 preenchem), `lib/app/platform/platform.dart` (export condicional: `export 'platform_io.dart' if (dart.library.js_interop) 'platform_web.dart';`)
- Modify: `lib/app/composition_root.dart`, `lib/main.dart`, `lib/app/ui/photo_light.dart`, `lib/app/ui/settings_pin_gate.dart`, `lib/features/activation/adapters/outbound/secure_storage_profile_store.dart`, `lib/infrastructure/database/instance_lock.dart`, testes que usam `bootTerminal`, `photoLight.load`, `settingsPinAttempts.load` e `logoFile`

**Interfaces:**
- Produces (`terminal_platform.dart`):
  ```dart
  abstract interface class InstanceGuard { Future<void> release(); }
  abstract interface class PrefsStore { Future<String?> read(String name); Future<void> write(String name, String value); }
  abstract interface class BytesSlot { Future<Uint8List?> read(); Future<void> write(Uint8List? bytes); }
  abstract interface class TerminalPlatform {
    String get os;                                         // 'android' | 'web' | Platform.operatingSystem
    Future<({String? model, int? sdkInt})> describe();
    Future<InstanceGuard?> acquireInstance();              // null = outra instância
    PrefsStore get prefs;
    DeviceCredentialStore get credentials;
    Future<StorageOpenResult> openStorage(DeviceCredentialStore credentials);
    DeviceKey get deviceKey;
    DeviceProfileStore get profiles;
    ClockSignalSource clockSignals(void Function(String code) onFallback);
    DeviceHttpTransport get transport;
    bool get faceRecognition;                              // io: true; web: false
    Future<AppUpdates?> updates(IncidentLog incidents);    // web: null
  }
  TerminalPlatform createTerminalPlatform();              // em platform_io.dart e platform_web.dart
  ```
- `composition_root.dart`: `Future<BootResult> bootTerminal({TerminalPlatform? platform, DeviceCredentialStore? credentials, DeviceApi? deviceApi, FaceApi? faceApi, EventsApi? eventsApi, DeviceKey? deviceKey, DeviceProfileStore? profiles, FaceEngine? faceEngine})`, sem `dart:io` nem `path_provider`. A ordem do boot é a mesma (lock → prefs → storage → …).
- `IoTerminalPlatform({Directory? dataDirectory})` em `platform_io.dart`: o comportamento atual inteiro (`getApplicationSupportDirectory`, `InstanceLock` com `terminal.lock`, `terminal-prefs.json`, `settings-pin-attempts.json`, `terminal.db` via `openTerminalStorage`, `AndroidKeystoreDeviceKey`, `SecureStorageProfileStore(logo: FileBytesSlot(File('…/company-logo.img')))`, `AndroidClockSignalSource` / `DartClockSignalSource`, `_androidPlatform`, `_androidUpdates`).
- `PhotoLightSetting.load(PrefsStore prefs)` (nome `terminal-prefs.json`) e `PinAttempts.load(PrefsStore prefs)` (nome `settings-pin-attempts.json`), com o JSON e a escrita atômica de hoje dentro do `FilePrefsStore(Directory)`.
- `SecureStorageProfileStore({FlutterSecureStorage? storage, BytesSlot? logo})`.
- `InstanceLock implements InstanceGuard`. `TerminalServices.lock` passa a ser `InstanceGuard`.
- `TerminalServices` ganha `final bool faceRecognition`.

- [ ] **Step 1:** atualizar os testes de boot para `bootTerminal(platform: IoTerminalPlatform(dataDirectory: dir), credentials: …)`, e os de foto/PIN/logo para `FilePrefsStore(dir)` / `FileBytesSlot(file)`. As expectativas não mudam (mesmos arquivos e nomes).
- [ ] **Step 2:** `flutter test` → FAIL de compilação.
- [ ] **Step 3:** mover o código para `platform_io.dart` e deixar o `composition_root` neutro. Em `main.dart`: `bootTerminal(platform: createTerminalPlatform())`. A detecção de "tablet deitado" usa `kIsWeb` para não chamar `setPreferredOrientations` no navegador. `Diagnostics` (ApplicationExitInfo) só roda quando `!kIsWeb`.
- [ ] **Step 4:** `flutter test` inteiro PASS, `flutter analyze` sem avisos novos e `flutter build apk --debug` compila.
- [ ] **Step 5:** commit `refactor(boot): peças de plataforma atrás de TerminalPlatform`.

### Task 5: Tablet — armazenamento, trava de aba e tela acesa na web

**Files:**
- Create: `lib/infrastructure/database/terminal_storage_web.dart`, `lib/infrastructure/database/web_instance_lock.dart`, `lib/app/platform/web_prefs_store.dart` (localStorage, prefixo `ponto.`), `lib/app/ui/keep_screen_on_web.dart`, `tools/fetch_web_assets.sh`
- Modify: `lib/app/platform/platform_web.dart`, `lib/app/ui/keep_screen_on.dart` (export condicional), `lib/infrastructure/database/terminal_storage.dart` (só o enum: novo valor `volatileOnly`), `.gitignore` (`web/sqlite3.wasm`, `web/drift_worker.js`, `web/ort/`)
- Test: `test/web/web_storage_test.dart`, `test/web/web_instance_lock_test.dart` (`@TestOn('browser')`)

**Interfaces:**
- Produces: `Future<StorageOpenResult> openWebTerminalStorage({required DeviceCredentialStore credentials, String name = 'ponto-terminal'})`. Usa `WasmDatabase.probe`/`open` com `sqlite3Uri: Uri.parse('sqlite3.wasm')` e `driftWorkerUri: Uri.parse('drift_worker.js')`, sem chave. A tabela de decisão web:

  | banco existe | inicializado | ação |
  |---|---|---|
  | não | não | cria |
  | não | sim | BLOQUEIA `databaseMissing` |
  | sim | não | apaga (`deleteDatabase`) e cria |
  | sim | sim | abre |

  Se `chosenImplementation` for `WasmStorageImplementation.inMemory` → `StorageBlocked(StorageBlockReason.volatileOnly)`. Isso vira `STORAGE_volatileOnly` na manutenção.
- Produces: `class WebInstanceLock implements InstanceGuard { static Future<WebInstanceLock?> tryAcquire(String name); }` via `navigator.locks.request(name, {ifAvailable: true}, cb)`. O `cb` segura uma Promise até `release()`. `lock == null` → `null`.
- Produces: `Future<void> setKeepScreenOn(bool on)` na web: `navigator.wakeLock.request('screen')`. Pede de novo no `visibilitychange` quando a aba volta, enquanto `on`. Navegador sem Wake Lock → não faz nada.
- `tools/fetch_web_assets.sh`: baixa `sqlite3.wasm` (release `sqlite3-3.9.1` de simolus3/sqlite3.dart), `drift_worker.js` (release `drift-2.35.4`) e, do tarball npm `onnxruntime-web-1.31.1.tgz`, os arquivos `ort.wasm.min.js` + `ort-wasm-simd-threaded.wasm` + `ort-wasm-simd-threaded.mjs` para `web/ort/`. Tem o mesmo formato de `fetch_models.sh`: o SHA-256 de cada arquivo fica fixo no script, e quem implementa anota o valor na primeira execução.
- `MaintenanceHome`: texto para `ANOTHER_INSTANCE` ("Este terminal já está aberto em outra aba.") e para `STORAGE_volatileOnly` ("Este navegador não guarda dados (janela anônima?). Abra numa janela normal."). Confira os textos que já existem antes de criar outros.

- [ ] **Step 1:** testes web:
  - `cria, fecha e reabre mantendo os eventos`: grava 1 evento com `DriftLocalEventStore`, fecha, reabre e vê o evento (pontos 5 e 1 do Review Focus).
  - `inicializado e banco sumiu → databaseMissing`.
  - `segunda trava com o mesmo nome → null`; depois de `release()`, consegue de novo (ponto 2).
- [ ] **Step 2:** `bash tools/fetch_web_assets.sh` e depois `flutter test --platform chrome test/web/` → FAIL.
- [ ] **Step 3:** implementar e ligar em `WebTerminalPlatform` (`acquireInstance`, `prefs`, `openStorage`).
- [ ] **Step 4:** testes web PASS e `flutter test` (VM) verde.
- [ ] **Step 5:** commit `feat(web): banco no navegador, trava de aba e tela acesa`.

### Task 6: Tablet — chave e dados do aparelho na web

**Files:**
- Create: `lib/features/activation/adapters/outbound/web_crypto_device_key.dart`, `lib/app/platform/secure_storage_bytes_slot.dart`
- Modify: `lib/app/platform/platform_web.dart`
- Test: `test/web/web_crypto_device_key_test.dart` (`@TestOn('browser')`)

**Interfaces:**
- Produces: `class WebCryptoDeviceKey implements DeviceKey`. `ensure()` usa `crypto.subtle.generateKey({name:'ECDSA', namedCurve:'P-256'}, extractable: false, ['sign'])` e guarda o `CryptoKeyPair` no IndexedDB (banco `ponto-terminal-keys`, store `keys`, chave `device`). É idempotente, devolve `DeviceKeyInfo(publicKey: <JWK x,y da pública>, hardwareBacked: false)`, e `sign()` usa ECDSA/SHA-256 e já devolve r‖s de 64 bytes.
- `WebTerminalPlatform`: `os = 'web'`; `describe()` → `(model: <navegador e versão via navigator.userAgentData ou userAgent, ≤120>, sdkInt: null)`; `credentials = SecureStorageCredentialStore()` (o flutter_secure_storage tem versão web); `profiles = SecureStorageProfileStore(logo: SecureStorageBytesSlot('company_logo'))` (base64); `clockSignals = DartClockSignalSource()`; `transport = WebDeviceHttpTransport()`; `faceRecognition = false`; `updates → null`.

- [ ] **Step 1:** testes: `ensure` duas vezes → mesma JWK; `sign` → 64 bytes, e a verificação com `crypto.subtle.verify` usando a pública dá `true`; `hardwareBacked == false`.
- [ ] **Step 2:** `flutter test --platform chrome test/web/web_crypto_device_key_test.dart` → FAIL.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** PASS. Teste a mais com `test/support/activation_fakes.dart`: `TerminalSession` com `WebCryptoDeviceKey` ativa contra a API falsa, e a assinatura confere (o mesmo caso do teste de sessão atual, rodado no Chrome).
- [ ] **Step 5:** commit `feat(web): chave do terminal no navegador (WebCrypto)`.

### Task 7: Tablet — câmera, detecção e foto na web; rosto desligado

**Files:**
- Create: `packages/face_engine/lib/face_engine_web.dart` (plugin web), `web/face/ponto_face.js`, `lib/app/ui/face_camera_web.dart`, `lib/app/ui/face_camera_factory.dart` (+ `_io`/`_web`)
- Modify: `packages/face_engine/pubspec.yaml` (`web: pluginClass: FaceEngineWeb, fileName: face_engine_web.dart`; dependência `flutter_web_plugins: sdk: flutter`), `packages/face_engine/lib/face_engine.dart` (`CameraFrame` ganha `final Uint8List? rgba;` opcional, e `detect`/`jpegFromFrame` mandam `'rgba'` só quando não for null), `lib/app/face_terminal.dart`, `lib/app/ui/punch_screen.dart`, `lib/features/face/application/use_cases/roster_sync.dart`, `lib/app/composition_root.dart`
- Test: `test/integration/roster_sync_test.dart`, `test/ui/face_screens_test.dart`, `test/web/face_engine_web_test.dart` (`@TestOn('browser')`)

**Interfaces:**
- O plugin web atende o MESMO canal `br.com.ponto/face_engine`: `loadDetector{asset}` → `pontoFace.loadDetector('assets/' + asset)`; `detect{rgba,width,height,rotation,scoreThreshold}` → `{cells: Float32List, scale, width, height, inferenceMs, totalMs}` no mesmo formato do Android (19 valores por célula, já filtradas pelo limiar, decodificadas em Dart por `decodeYunet`); `jpegFromFrame{rgba,width,height,rotation,maxSide,quality,maxBytes}` → JPEG via canvas, com a qualidade baixando até caber em `maxBytes`, senão erro; `load`/`embed` → `PlatformException(code: 'unsupported_on_web')`.
- `ponto_face.js`: expõe `window.pontoFace = { loadDetector(url), detect(rgba, w, h, rotation, threshold), jpeg(rgba, w, h, rotation, maxSide, quality, maxBytes) }`. Usa `ort.InferenceSession.create` com `executionProviders: ['wasm']` e `ort.env.wasm.wasmPaths = 'ort/'`. O preparo do quadro é portado de `Ponto_eletronico_backend/src/modules/faces/adapters/outbound/onnx/onnx-face-embedder.ts` (YuNet: 1×3×640×640 BGR 0–255, encaixe no canto superior esquerdo, sobra preta) e as células seguem o `yunet.dart` (`yunetCellLength = 19`).
- `WebFaceCamera`: mesmo construtor de `FaceCamera` (`engine`, `onFrame`, `light`, `onScreenBoost`, `lightHold`). Usa `getUserMedia({video: {facingMode: 'user', width: 640, height: 480}})`, um `<video>` espelhado em `HtmlElementView` e um quadro a cada 200 ms (descarta se o anterior ainda estiver em análise). Monta `CameraFrame(nv21: Uint8List(0), width, height, rotation: 0, rgba: …)`. Com `NotAllowedError`, mostra "Permita o uso da câmera no navegador."; com outro erro, "Câmera indisponível (<name>)."
- `Widget buildFaceCamera({Key? key, required FaceEngine engine, required FrameHandler onFrame, ValueListenable<bool>? light})`: o `face_terminal.dart` usa isto no lugar de `FaceCamera(...)`.
- `FaceTerminal({…, required bool recognition})`: `start()` sempre chama `loadDetector()`, e chama `load(SfaceModel.fp32)` só se `recognition`. `bool get recognition`.
- `PunchScreen({…, required bool faceRecognition})`: com `false`, a opção de rosto some de "Formas disponíveis para registro de ponto" e `_canScan` é `false`. O código + foto continua igual.
- `RosterSync({…, bool keepFaces = true})`: com `false`, `RosterUpsertDto` vira `RevokeCredential` daquele `credentialId`. Assim nenhum vetor é gravado, e as revisões e o "applied" seguem iguais. `composition_root` passa `keepFaces: platform.faceRecognition`.

- [ ] **Step 1:** testes:
  - `roster_sync_test`: `keepFaces: false` com um `RosterUpsertDto` e um `RosterUpsertCodeDto` → o store fica com 0 rostos e 1 código, e `applied` é enviado com a mesma revisão.
  - `face_screens_test`: `faceRecognition: false` → não acha o texto/ícone da opção de rosto, e o teclado do código aparece.
  - `face_engine_web_test` (Chrome): com o YuNet carregado e uma foto de teste com um rosto (imagem livre de direitos em `test/assets/`, nunca de funcionário), `detect` → `observations.length == 1`; `jpegFromFrame` → começa com `FF D8 FF` e tem `≤ 200000` bytes; `embed` → `PlatformException` `unsupported_on_web`.
  - Câmera negada (`WebFaceCamera` com um `getUserMedia` falso que lança `NotAllowedError`) → o texto "Permita o uso da câmera no navegador." aparece (ponto 3 do Review Focus).
- [ ] **Step 2:** `flutter test` e `flutter test --platform chrome test/web/` → FAIL.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** tudo PASS. Os testes do Android (`face_screens_test` com `faceRecognition: true`) seguem iguais.
- [ ] **Step 5:** commit `feat(web): câmera, detecção e foto no navegador; rosto desligado na web`.

### Task 8: Tablet — casca web, build e Railway

**Files:**
- Modify: `web/index.html` (`lang="pt-BR"`, título "Terminal de ponto", `<script src="ort/ort.wasm.min.js">` e `<script src="face/ponto_face.js">` antes do `flutter_bootstrap.js`), `web/manifest.json` (nome "Terminal de ponto", `display: fullscreen`, cores do tema), `README.md` (seção "Versão web" com as limitações do spec e os comandos)
- Create: `Dockerfile.web`, `deploy/Caddyfile`, `railway.json` (builder Dockerfile → `Dockerfile.web`)

**Decisões:**
- `Dockerfile.web`: estágio 1 com Flutter 3.47.9 (imagem `ghcr.io/cirruslabs/flutter:3.47.9`; se a tag não existir, clonar `flutter` na tag 3.47.9). Roda `bash tools/fetch_models.sh`, `bash tools/fetch_web_assets.sh` e `flutter build web --release --no-web-resources-cdn --dart-define=PONTO_API_BASE_URL=https://api-ponto.margemshop.com.br`, e depois apaga `build/web/assets/assets/models/face_recognition_*` (o SFace não vai para o site). Estágio 2: `caddy:2-alpine` servindo `build/web` em `:{$PORT}`.
- Caddyfile: `Content-Security-Policy: default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; connect-src 'self' https://api-ponto.margemshop.com.br; img-src 'self' data: blob:; media-src 'self' blob: mediastream:; style-src 'self' 'unsafe-inline'; worker-src 'self' blob:; font-src 'self'; frame-ancestors 'none'`, `Permissions-Policy: camera=(self), screen-wake-lock=(self), microphone=(), geolocation=()`, `Cross-Origin-Opener-Policy: same-origin`, `Cross-Origin-Embedder-Policy: require-corp` (libera o modo OPFS do drift), `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `Cache-Control: no-cache` em `index.html`, `flutter_bootstrap.js` e `flutter_service_worker.js`, e `.wasm` com `application/wasm`.

- [ ] **Step 1:** `docker build -f Dockerfile.web -t terminal-web .` e `docker run -e PORT=8080 -p 8080:8080 terminal-web`. Esperado: `curl -I http://localhost:8080/` traz os headers acima, e `curl -I http://localhost:8080/sqlite3.wasm` traz `application/wasm`.
- [ ] **Step 2:** commit `feat(web): build e hospedagem do terminal web`.

### Task 9: Os dois ambientes de ponta a ponta, depois publicar

- [ ] **Step 1 (Android):** `flutter test`, `flutter analyze` e `flutter build apk --release`. Depois, `apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk` → SHA-256 `05bc…7a82`. Instalar no emulador e conferir ativação, ponto por código e rosto como hoje.
- [ ] **Step 2 (web, local):** subir o ambiente local (`node C:\Users\Micro\Desktop\worktrees\burp-local\iniciar.mjs`, backend :3100 com o branch da Task 1 e `DEVICE_WEB_ORIGINS=http://localhost:8080`) e servir o build web apontando para `http://localhost:3100`. Roteiro: ativar com código do portal local → o portal mostra "Navegador" → ponto por código + foto → DevTools off-line → mais um ponto → recarregar a página → on-line → os dois chegam no portal → abrir a segunda aba (manutenção) → janela anônima (bloqueio).
- [ ] **Step 3:** mandar as fotos das telas web à dona e esperar o ok.
- [ ] **Step 4:** PRs na ordem backend → portal → tablet, com o CI local verde em cada um.
- [ ] **Step 5 (publicar, só com o ok da dona):** merge do backend e `DEVICE_WEB_ORIGINS=https://terminal.margemshop.com.br` na Railway. Depois, serviço novo `terminal-web` no projeto da Railway ligado ao repositório do tablet (branch `main`, `Dockerfile.web`), domínio `terminal.margemshop.com.br` (CNAME na Hostinger) e conferência em produção com um terminal de teste. Por fim, atualizar a memória.
