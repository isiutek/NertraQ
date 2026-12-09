import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netraq/app.dart';
import 'package:netraq/design/components/q_badge.dart';
import 'package:netraq/features/servers/server_summary.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester,
      {ThemeMode mode = ThemeMode.dark}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(NetraQApp(themeMode: mode));
    await tester.pumpAndSettle();
  }

  testWidgets('daftar server demo menampilkan status dan lencana Q',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('web-prod'), findsOneWidget);
    expect(find.text('lab-lama'), findsOneWidget);
    expect(find.byType(QBadge), findsNWidgets(3));
    expect(find.text('2 dari 3 server perlu perhatian'), findsOneWidget);
    expect(find.text('1 server belum memakai koneksi tahan-kuantum'),
        findsOneWidget);
  });

  testWidgets('mengetuk server membuka detail kesiapan kuantum',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('lab-lama'));
    await tester.pumpAndSettle();

    expect(find.text('Kesiapan kuantum'), findsOneWidget);
    expect(find.text('Belum siap'), findsOneWidget);
    expect(find.textContaining('Koneksi belum tahan-kuantum'), findsWidgets);
  });

  testWidgets('navigasi ke tab Terminal', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Terminal'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Terminal SSH multi-tab'), findsOneWidget);
  });

  testWidgets('tema terang juga bisa dirender', (tester) async {
    await pumpApp(tester, mode: ThemeMode.light);
    expect(find.text('Server'), findsWidgets);
  });

  test('kesehatan server mengikuti ambang alert', () {
    final servers = {for (final s in demoServers()) s.id: s};
    expect(servers['web-prod']!.health, ServerHealth.healthy);
    expect(servers['db-prod']!.health, ServerHealth.warning);
    expect(servers['lab-lama']!.health, ServerHealth.critical);
    expect(servers['web-prod']!.qScore.connectionPostQuantum, isTrue);
    expect(servers['lab-lama']!.qScore.connectionPostQuantum, isFalse);
  });
}
