import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/menu/menu_page.dart';

import 'fakes/fake_place_repository.dart';

Future<void> pumpMenu(
  WidgetTester tester,
  FakePlaceRepository repository,
) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MenuPage(repository: repository),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menu menampilkan semua item', (tester) async {
    await pumpMenu(tester, FakePlaceRepository());

    for (final label in [
      'Pengaturan',
      'Notifikasi',
      'Aktivitas',
      'Perizinan Aplikasi',
      'Bahasa',
      'Mode Gelap',
      'Tentang',
      'Keluar',
    ]) {
      expect(
        find.descendant(of: find.byType(ListView), matching: find.text(label)),
        findsOneWidget,
      );
    }
  });

  testWidgets('mode gelap masih nonaktif', (tester) async {
    await pumpMenu(tester, FakePlaceRepository());

    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
    expect(find.text('Segera hadir'), findsOneWidget);
  });

  testWidgets('bahasa membuka sheet pilihan', (tester) async {
    await pumpMenu(tester, FakePlaceRepository());

    await tester.tap(find.text('Bahasa'));
    await tester.pumpAndSettle();

    expect(find.text('Bahasa Indonesia'), findsOneWidget);
    expect(find.text('Aktif'), findsOneWidget);
  });

  testWidgets('keluar minta konfirmasi sebelum sign out', (tester) async {
    final repository = FakePlaceRepository();
    await pumpMenu(tester, repository);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsNothing);
    expect(repository.signedIn, isTrue);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(repository.signedIn, isFalse);
  });
}
