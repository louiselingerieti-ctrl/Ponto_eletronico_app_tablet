# Trava de 5 minutos por pessoa no terminal — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a mesma pessoa só registra novo ponto no terminal 5 min depois do último; dentro do prazo nada é gravado e a tela avisa.

**Architecture:** backend recusa ponto do terminal do mesmo vínculo a < 5 min (parâmetro já existente de `app.terminal_punch_context`); tablet consulta o último ponto da pessoa no livro local (drift) além da memória, então a trava sobrevive a reinício.

**Tech Stack:** NestJS + Postgres (backend, jest); Flutter/Dart + drift (tablet, flutter_test).

**Spec:** `docs/superpowers/specs/2026-12-02-trava-5-minutos-design.md` (repo do tablet).

## Global Constraints
- Terminal: 5 minutos (`300` s). App do colaborador continua `MIN_GAP_SECONDS = 60`.
- Janela pela diferença absoluta de horário.
- Sem migração.
- Tablet versão `0.3.5+9` (pubspec e `appVersion` em `lib/app/composition_root.dart`).
- Mensagem: `Ponto já registrado — <Nome> — HH:mm` + linha `Aguarde alguns minutos para registrar de novo.`

## Review Focus
- Relógio do tablet atrasado/adiantado: ponto de 4 min no "futuro" também conta como recente (diferença absoluta) — teste no Task 2.
- Reinício do app logo após bater: a memória zera, o livro local segura — teste no Task 2.
- Duas pessoas diferentes em sequência: a trava é por pessoa, a segunda grava — teste no Task 2.
- Ponto do app do colaborador a 2 min de um do terminal: o terminal recusa (o contexto vê todas as origens) — coberto pelo teste existente de origens + Task 1.
- Exatamente 5 min depois: grava (limite exclusivo `< 5 min`) — testes nos Tasks 1 e 2.

---

### Task 1: Backend — 5 min entre pontos do terminal

**Files:**
- Modify: `src/modules/punches/domain/punch.ts` (constante nova junto de `MIN_GAP_SECONDS`)
- Modify: `src/modules/punches/application/use-cases/terminal-punch-ingestion.ts` (passar a constante nova a `terminalContext`)
- Test: `test/integration/faces-terminal.int-spec.ts` (bloco "lote de pontos")

**Interfaces:**
- Produces: `export const TERMINAL_MIN_GAP_SECONDS = 300;` em `domain/punch.ts`.

- [ ] **Step 1: Teste que falha** — em "recusas por evento", o caso `tooSoon` passa de +30 s para **+4 min** (`08:04:00`) e continua `['REJECTED', 'punch_too_soon']`; novo teste `'terminal: 5 min ou mais depois do último ponto → aceito'` com um evento às `2026-12-04T08:00:00-03:00` e outro às `08:05:00` → ambos `ACCEPTED` (`entry`, `exit`).
- [ ] **Step 2:** `npm run build && node --experimental-vm-modules node_modules/jest/bin/jest.js --runInBand --selectProjects integration --testPathPatterns faces-terminal` → o caso de 4 min FALHA (hoje aceita).
- [ ] **Step 3:** criar `TERMINAL_MIN_GAP_SECONDS = 300` e usá-la em `TerminalPunchIngestion.store` no lugar de `MIN_GAP_SECONDS`; atualizar o texto do código `punch_too_soon` no contrato do controller (`device-events.controller.ts`) se mencionar 60 s.
- [ ] **Step 4:** mesmo comando → PASSA; `npm test` inteiro passa (app do colaborador intacto).
- [ ] **Step 5:** commit `feat(ponto): terminal só aceita novo ponto do mesmo vínculo 5 min depois`.

### Task 2: Tablet — trava de 5 min lendo o livro local

**Files:**
- Modify: `lib/features/face/domain/face_policy.dart` (`repeatWindow` → `Duration(minutes: 5)`)
- Modify: `lib/features/punch/application/ports/local_event_store.dart` (método novo)
- Modify: `lib/features/punch/adapters/outbound/drift_local_event_store.dart` (implementação)
- Modify: `lib/features/face/application/use_cases/recognize_and_punch.dart` (consulta o livro quando a memória não tem)
- Modify: `lib/app/composition_root.dart` (injeta o livro; `appVersion = '0.3.5+9'`), `pubspec.yaml` (`0.3.5+9`)
- Modify: `lib/app/ui/punch_screen.dart` (`outcomeText` de `AlreadyRegistered` + segunda linha)
- Test: `test/integration/recognize_and_punch_test.dart`, `test/integration/storage_test.dart` (ou o teste do store drift existente), `test/ui/face_screens_test.dart`

**Interfaces:**
- Produces: `Future<DateTime?> lastPunchAtOf(String personId);` em `LocalEventStore` — maior `occurredAtUtcMs` da pessoa no livro, como `DateTime` UTC; `null` se nunca bateu.
- Produces: `RecognizeAndPunch({..., required LocalEventStore ledger})` — novo parâmetro obrigatório.
- Consumes: `AlreadyRegistered(displayName, at)` (existente).

- [ ] **Step 1: Testes que falham**
  - store: `'lastPunchAtOf devolve o último ponto da pessoa e null para quem nunca bateu'` — dois eventos da pessoa A (08:00 e 08:10 UTC) e um da B → A = 08:10, C = null.
  - caso de uso: `'mesma pessoa a menos de 5 min → AlreadyRegistered e nada gravado'` (4 min depois; contagem de eventos no livro não muda).
  - `'5 min depois → registra de novo'`.
  - `'depois de recriar o caso de uso (reinício), a trava continua pelo livro local'` (nova instância de `RecognizeAndPunch` com o mesmo livro, 2 min depois → `AlreadyRegistered` com o horário do livro).
  - `'relógio do tablet voltou 4 min → ainda conta como recente'`.
  - `'outra pessoa logo em seguida → registra'`.
  - UI: `AlreadyRegistered` mostra `Ponto já registrado — Maria S. — 08:02` e `Aguarde alguns minutos para registrar de novo.`
- [ ] **Step 2:** `flutter test test/integration/recognize_and_punch_test.dart test/ui/face_screens_test.dart` (+ o do store) → FALHAM.
- [ ] **Step 3:** implementar: `lastPunchAtOf` com `select max(occurred_at_utc_ms) … where person_id = ?`; em `afterLiveness`, se `_guard.recent` for null, `final last = await _ledger.lastPunchAtOf(entry.personId)` e, se `now.difference(last).abs() < FacePolicy.repeatWindow`, devolver `AlreadyRegistered(entry.displayName, last.toLocal())`; `repeatWindow` = 5 min; mensagem na UI; versões.
- [ ] **Step 4:** `flutter analyze` (app e `packages/face_engine`) sem problemas; `flutter test` inteiro passa.
- [ ] **Step 5:** commit `feat(terminal): mesma pessoa só bate de novo 5 min depois, mesmo após reiniciar (v0.3.5)`.

### Task 3: Publicação (com autorização do responsável)
- [ ] PR e merge do backend; acompanhar CI e deploy na Railway (`/health/ready` 200).
- [ ] `flutter build apk --release`; conferir assinatura `05:BC:12:88…:38:7A:82` e as classes `ai/onnxruntime` no `classes.dex`.
- [ ] PR e merge do tablet; pré-release `v0.3.5-teste.1` com APK e `.sha256`; link direto para o responsável.
