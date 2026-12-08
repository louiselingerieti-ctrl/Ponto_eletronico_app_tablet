import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/photo_light.dart';
import 'package:ponto_terminal/app/ui/settings_screen.dart';
import 'package:ponto_terminal/features/activation/application/ports/device_profile_store.dart';
import 'package:ponto_terminal/features/activation/application/terminal_state.dart';
import 'package:ponto_terminal/features/report/application/ports/terminal_report.dart';
import 'package:ponto_terminal/features/sync/application/ports/sync_queue.dart';
import 'package:ponto_terminal/features/sync/domain/sync_state.dart';

import 'face_screens_test.dart' show pump;
import 'fake_terminal_report.dart';

void main() {
  final hoje = DateTime(2026, 12, 3);
  late TerminalState? state;
  late SyncCounts counts;
  late int syncs;
  late ChangeNotifier refresh;
  late FakeTerminalReport report;

  Ready ready({bool online = true}) => Ready(
        profile: DeviceProfile(name: 'Tablet da recepção', establishmentName: 'Loja Centro', lastContactAt: DateTime(2026, 12, 3, 9, 15)),
        online: online,
        pendingCount: 4,
        clockQuality: 'TRUSTED',
      );

  Future<void> open(WidgetTester t, {PhotoLightSetting? photoLight}) => pump(
        t,
        SettingsScreen(
          readState: () => state,
          rosterCount: () => 12,
          loadCounts: () async => counts,
          report: report,
          deviceId: () async => 'dev-7f3a',
          deviceModel: 'Samsung Tab A9',
          sync: () async {
            syncs++;
            counts = const SyncCounts({SyncState.acked: 44});
          },
          refresh: refresh,
          appVersion: '0.5.2+14',
          today: hoje,
          updateLabel: () => 'Versão 0.5.4 pronta para instalar',
          photoLight: photoLight,
        ),
      );

  setUp(() {
    state = ready();
    counts = const SyncCounts({SyncState.pending: 3, SyncState.inFlight: 1, SyncState.acked: 40, SyncState.rejectedReview: 2});
    syncs = 0;
    refresh = ChangeNotifier();
    report = FakeTerminalReport(
      punchRows: [
        PunchRow(eventId: 'e1', personId: 'p1', displayName: 'Maria Silva', occurredAt: DateTime(2026, 12, 3, 8, 5).toUtc(), state: SyncState.acked),
        PunchRow(eventId: 'e2', personId: 'p2', displayName: 'João Souza', occurredAt: DateTime(2026, 12, 3, 9, 10).toUtc(), state: SyncState.pending),
        PunchRow(eventId: 'e3', personId: 'p3', displayName: null, occurredAt: DateTime(2026, 12, 3, 10, 2).toUtc(), state: SyncState.rejectedReview),
      ],
      incidents: [TerminalIncident(code: 'DEVICE_REVOKED', occurredAt: DateTime.utc(2026, 12, 2, 18), detail: null)],
    );
  });

  testWidgets('mostra o que está guardado neste tablet', (t) async {
    await open(t);
    await t.pump();
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('dev-7f3a'), findsOneWidget, reason: 'identificador do dispositivo');
    expect(find.text('Samsung Tab A9'), findsOneWidget, reason: 'modelo do aparelho');
    expect(find.text('Tablet da recepção'), findsNothing, reason: 'o nome do tablet não é mais o destaque');
    expect(find.text('Loja Centro'), findsOneWidget);
    expect(find.text('Versão 0.5.4 pronta para instalar'), findsOneWidget, reason: 'situação da atualização');
    expect(find.text('Pontos registrados'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Pontos pendentes'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Aguardando envio'), findsOneWidget);
    expect(find.text('4'), findsOneWidget, reason: 'pendentes + em envio');
    expect(find.text('Já enviados'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    expect(find.text('Para revisão no portal'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Rostos cadastrados'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Versão do aplicativo'), findsOneWidget);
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
    expect(find.text('Voltar'), findsNothing, reason: 'no layout largo o botão é só o ícone');
    expect(find.byTooltip('Voltar'), findsNothing);
    expect(find.bySemanticsLabel('Voltar'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('aba Pontos: tabela com funcionário, hora e status', (t) async {
    await open(t);
    await t.pump();
    await t.tap(find.text('Pontos'));
    await t.pump();
    expect(find.text('Maria Silva'), findsOneWidget);
    expect(find.text('João Souza'), findsOneWidget);
    expect(find.text('Sem cadastro neste tablet'), findsOneWidget);
    expect(find.text('Sincronizado'), findsOneWidget);
    expect(find.text('Pendente'), findsOneWidget);
    expect(find.text('Revisar no portal'), findsOneWidget);
    expect(find.text('09:10:00'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('aba Pontos: "Só pendentes" esconde os já sincronizados', (t) async {
    await open(t);
    await t.pump();
    await t.tap(find.text('Pontos'));
    await t.pump();
    await t.tap(find.byType(Switch));
    await t.pump();
    await t.pump();
    expect(find.text('Maria Silva'), findsNothing);
    expect(find.text('João Souza'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('aba Logs de uso traduz a ocorrência e mostra o código', (t) async {
    await open(t);
    await t.pump();
    await t.tap(find.text('Logs de uso'));
    await t.pump();
    expect(find.text('Tablet revogado pelo servidor'), findsOneWidget);
    expect(find.text('DEVICE_REVOKED'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('abas do RH aparecem bloqueadas e explicam que é pelo portal', (t) async {
    await open(t);
    await t.pump();
    await t.tap(find.text('Colaboradores'));
    await t.pump();
    expect(find.text('Esta parte é administrada pelo portal, com o acesso do RH.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Geral: chave "Luz na hora da foto" liga e desliga a opção do tablet', (t) async {
    final luz = PhotoLightSetting();
    await open(t, photoLight: luz);
    await t.pump();
    expect(find.text('Luz na hora da foto'), findsOneWidget);
    final chave = find.byKey(const ValueKey('photo-light'));
    expect(t.widget<Switch>(chave).value, isFalse);
    await t.ensureVisible(chave);
    await t.tap(chave);
    await t.pump();
    expect(luz.value, isTrue);
    expect(t.widget<Switch>(chave).value, isTrue);
    await t.tap(chave);
    await t.pump();
    expect(luz.value, isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sem a opção: a seção Câmera não aparece', (t) async {
    await open(t);
    await t.pump();
    expect(find.text('Luz na hora da foto'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
