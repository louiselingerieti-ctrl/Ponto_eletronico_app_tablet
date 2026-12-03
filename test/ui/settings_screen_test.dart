import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/settings_screen.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';
import 'package:ponto_terminal/features/sync/application/ports/sync_queue.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';

import 'face_screens_test.dart' show pump;

void main() {
  late TerminalState? state;
  late SyncCounts counts;
  late int syncs;
  late ChangeNotifier refresh;

  Ready ready({bool online = true}) => Ready(
        profile: DeviceProfile(name: 'Tablet da recepção', establishmentName: 'Loja Centro', lastContactAt: DateTime(2026, 12, 3, 9, 15)),
        online: online,
        pendingCount: 4,
        clockQuality: 'TRUSTED',
      );

  Future<void> open(WidgetTester t) => pump(
        t,
        SettingsScreen(
          readState: () => state,
          rosterCount: () => 12,
          loadCounts: () async => counts,
          sync: () async {
            syncs++;
            counts = const SyncCounts({SyncState.acked: 44});
          },
          refresh: refresh,
          appVersion: '0.5.2+14',
        ),
      );

  setUp(() {
    state = ready();
    counts = const SyncCounts({SyncState.pending: 3, SyncState.inFlight: 1, SyncState.acked: 40, SyncState.rejectedReview: 2});
    syncs = 0;
    refresh = ChangeNotifier();
  });

  testWidgets('mostra o que está guardado neste tablet', (t) async {
    await open(t);
    await t.pump();
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Tablet da recepção'), findsOneWidget);
    expect(find.text('Loja Centro'), findsOneWidget);
    expect(find.text('Aguardando envio'), findsOneWidget);
    expect(find.text('4'), findsOneWidget, reason: 'pendentes + em envio');
    expect(find.text('Já enviados'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    expect(find.text('Para revisão no portal'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Rostos cadastrados'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Versão do app'), findsOneWidget);
    expect(find.text('0.5.2+14'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sincronizar agora chama a sincronização, atualiza os números e confirma', (t) async {
    await open(t);
    await t.pump();
    await t.tap(find.text('Sincronizar agora'));
    await t.pump();
    await t.pump();
    expect(syncs, 1);
    expect(find.text('Já enviados'), findsOneWidget);
    expect(find.text('44'), findsOneWidget, reason: 'contagem recarregada depois do envio');
    expect(find.textContaining('Sincronizado às'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sem conexão: avisa que os pontos continuam guardados', (t) async {
    state = ready(online: false);
    await open(t);
    await t.pump();
    await t.tap(find.text('Sincronizar agora'));
    await t.pump();
    await t.pump();
    expect(find.textContaining('Sem conexão com o servidor'), findsOneWidget);
    expect(find.textContaining('continuam guardados aqui'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('tem botão de voltar', (t) async {
    await open(t);
    await t.pump();
    expect(find.text('Voltar'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
