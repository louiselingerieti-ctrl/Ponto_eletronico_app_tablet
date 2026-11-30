import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/activation_screen.dart';
import 'package:ponto_terminal/app/ui/status_screen.dart';
import 'package:ponto_terminal/app/ui/theme.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';

/// Tablet deitado do protótipo (1280×800).
Future<void> pump(WidgetTester t, Widget child, {Brightness b = Brightness.light}) async {
  t.view.physicalSize = const Size(1280, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: terminalTheme(b), home: Scaffold(body: child)));
}

const profile = DeviceProfile(name: 'Tablet da recepção', establishmentName: 'Loja Centro');

void main() {
  group('ativação', () {
    testWidgets('digitar formata o código; o botão só libera com 8 caracteres e envia o código', (t) async {
      String? sent;
      await pump(t, ActivationScreen(state: const NeedsActivation(), onActivate: (c) async => sent = c));
      expect(find.text('Ativar este tablet'), findsOneWidget);
      final button = find.widgetWithText(FilledButton, 'Ativar tablet');
      expect(t.widget<FilledButton>(button).onPressed, isNull);

      await t.enterText(find.byType(TextField), 'k7qm3xp');
      await t.pump();
      expect(find.text('K7QM-3XP'), findsOneWidget);
      expect(t.widget<FilledButton>(button).onPressed, isNull);

      await t.enterText(find.byType(TextField), 'k7qm3xpa0');
      await t.pump();
      expect(find.text('K7QM-3XPA'), findsOneWidget, reason: 'o 0 não existe no alfabeto');
      await t.tap(button);
      expect(sent, 'K7QM-3XPA');
    });

    testWidgets('código inválido: mensagem no campo; some quando a pessoa corrige', (t) async {
      final key = GlobalKey();
      Widget screen(TerminalState s) => ActivationScreen(key: key, state: s, onActivate: (_) async {});
      await pump(t, screen(const NeedsActivation()));
      await t.enterText(find.byType(TextField), 'K7QM3XPA');
      await pump(t, screen(const ActivationFailed(ActivationError.invalidCode)));
      expect(find.textContaining('Código inválido ou expirado'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'K7QM3XPB');
      await t.pump();
      expect(find.textContaining('Código inválido ou expirado'), findsNothing);
    });

    testWidgets('cada falha mostra o aviso do protótipo; muitas tentativas trava o botão', (t) async {
      for (final (state, text) in [
        (const ActivationFailed(ActivationError.network), 'Sem internet.'),
        (const ActivationFailed(ActivationError.rateLimited, retryAfter: Duration(minutes: 7)), 'Aguarde 7 minutos antes de tentar de novo.'),
        (const ActivationFailed(ActivationError.scopeInactive), 'Estabelecimento desativado.'),
        (const ActivationFailed(ActivationError.unexpected, requestId: 'req-9'), 'req-9'),
      ]) {
        await pump(t, ActivationScreen(key: UniqueKey(), state: state, onActivate: (_) async {}));
        await t.enterText(find.byType(TextField), 'K7QM3XPA');
        await t.pump();
        expect(find.textContaining(text, findRichText: true), findsOneWidget, reason: '$state');
        final locked = t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Ativar tablet')).onPressed == null;
        expect(locked, state.error == ActivationError.rateLimited);
      }
    });

    testWidgets('ativando: as três etapas, com a atual destacada', (t) async {
      await pump(t, ActivationScreen(state: const Activating(ActivationStep.verifyingCode), onActivate: (_) async {}));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Ativando o tablet'), findsOneWidget);
      for (final s in ['Chave de segurança criada neste tablet', 'Conferindo o código com o servidor', 'Baixando a configuração do estabelecimento']) {
        expect(find.text(s), findsOneWidget);
      }
    });
  });

  group('terminal ativado', () {
    final at = DateTime(2026, 11, 30, 14, 32);

    testWidgets('conectado: relógio, nome, estabelecimento e aviso de que o ponto vem depois', (t) async {
      await pump(t, StatusScreen(state: Ready(profile: profile.copyWith(lastContactAt: at), online: true, pendingCount: 0, clockQuality: 'TRUSTED'), now: () => at));
      expect(find.text('14:32'), findsOneWidget);
      expect(find.text('segunda-feira, 30 de novembro'), findsOneWidget);
      expect(find.textContaining('Tablet da recepção', findRichText: true), findsOneWidget);
      expect(find.textContaining('Loja Centro', findRichText: true), findsOneWidget);
      expect(find.text('Conectado'), findsOneWidget);
      expect(find.textContaining('O registro de ponto ainda não está disponível', findRichText: true), findsOneWidget);
      expect(find.text('Confiável'), findsOneWidget);
      expect(find.text('agora'), findsOneWidget);
    });

    testWidgets('sem conexão: desde quando, e que continua funcionando', (t) async {
      await pump(
        t,
        StatusScreen(state: Ready(profile: profile.copyWith(lastContactAt: at), online: false, pendingCount: 3, clockQuality: 'UNCERTAIN'), now: () => at.add(const Duration(minutes: 30))),
        b: Brightness.dark,
      );
      expect(find.text('Sem conexão desde 14:32'), findsOneWidget);
      expect(find.textContaining('continua funcionando e tenta reconectar sozinho', findRichText: true), findsOneWidget);
      expect(find.text('há 30 min'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Incerto'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('bloqueios: suspenso, escopo desativado, revogado e manutenção', (t) async {
      for (final (state, title) in [
        (const Blocked(BlockedReason.suspended, profile), 'Terminal suspenso'),
        (const Blocked(BlockedReason.scopeInactive, profile), 'Estabelecimento desativado'),
        (const Blocked(BlockedReason.revoked, profile), 'Este tablet foi desativado'),
        (const Maintenance('STORAGE_keyMissing'), 'Manutenção necessária'),
      ]) {
        await pump(t, BlockedScreen(key: UniqueKey(), state: state));
        expect(find.text(title), findsOneWidget);
      }
      expect(find.textContaining('STORAGE_keyMissing'), findsOneWidget);
    });
  });

  test('tempo desde o último contato', () {
    final now = DateTime(2026, 11, 30, 14);
    expect(since(null, now), '—');
    expect(since(now.subtract(const Duration(seconds: 20)), now), 'agora');
    expect(since(now.subtract(const Duration(minutes: 30)), now), 'há 30 min');
    expect(since(now.subtract(const Duration(hours: 3)), now), 'há 3 h');
    expect(since(now.subtract(const Duration(days: 1)), now), 'há 1 dia');
  });
}
