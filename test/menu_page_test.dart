import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/menu/badge_guide_page.dart';
import 'package:hci_flutter/features/menu/menu_page.dart';
import 'package:hci_flutter/widgets/level_badge.dart';

import 'fakes/fake_place_repository.dart';

Future<void> pumpMenu(
  WidgetTester tester,
  FakePlaceRepository repository, {
  int? totalLikes,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MenuPage(repository: repository, totalLikes: totalLikes),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('menu menampilkan semua item', (tester) async {
    await pumpMenu(tester, FakePlaceRepository());

    for (final label in [
      'Pengaturan',
      'Notifikasi',
      'Panduan Badge',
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

  testWidgets('Panduan Badge menampilkan tiga contoh di samping username', (
    tester,
  ) async {
    await pumpMenu(tester, FakePlaceRepository(), totalLikes: 31);
    await tester.tap(find.text('Panduan Badge'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final guide = find.byType(BadgeGuidePage);
    expect(guide, findsOneWidget);
    final podium = find.descendant(
      of: guide,
      matching: find.byWidgetPredicate(
        (widget) => widget is LevelBadge && widget.size > 40,
      ),
    );
    expect(tester.widgetList<LevelBadge>(podium).map((b) => b.totalLikes), [
      50,
      100,
      25,
    ]);
    final gold = tester.getCenter(podium.at(1));
    expect(gold.dy, lessThan(tester.getCenter(podium.at(0)).dy));
    expect(gold.dy, lessThan(tester.getCenter(podium.at(2)).dy));
    expect(find.text('31 dari 50 like menuju Rajin Membantu'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      31 / 50,
    );
    final guideScroll = find.descendant(
      of: find.byType(BadgeGuidePage),
      matching: find.byType(Scrollable),
    );
    final explanation = find.textContaining('postinganmu yang masih tayang');
    await tester.scrollUntilVisible(explanation, 150, scrollable: guideScroll);
    expect(explanation, findsOneWidget);
    for (final likes in [25, 50, 100]) {
      final card = find.widgetWithText(Card, 'Minimal $likes like');
      await tester.scrollUntilVisible(card, 150, scrollable: guideScroll);
      expect(
        find.descendant(of: card, matching: find.text('@contoh_pengguna')),
        findsOneWidget,
      );
      final badge = find.descendant(
        of: card,
        matching: find.byType(LevelBadge),
      );
      expect(tester.widget<LevelBadge>(badge).totalLikes, likes);
    }
  });

  testWidgets('progres penuh saat level tertinggi tercapai', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: BadgeGuidePage(totalLikes: 130)),
    );
    expect(find.text('130 like · Level tertinggi tercapai'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      1,
    );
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
