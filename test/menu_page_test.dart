import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hci_flutter/core/config/app_preferences.dart';
import 'package:hci_flutter/core/config/browse_location.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/help/help_center_page.dart';
import 'package:hci_flutter/features/menu/badge_guide_page.dart';
import 'package:hci_flutter/features/menu/menu_page.dart';
import 'package:hci_flutter/l10n/app_localizations.dart';
import 'package:hci_flutter/l10n/l10n.dart';
import 'package:hci_flutter/widgets/level_badge.dart';

import 'fakes/fake_place_repository.dart';

Future<void> pumpMenu(
  WidgetTester tester,
  FakePlaceRepository repository, {
  int? totalLikes,
  AppPreferences? preferences,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  preferences ??= AppPreferences();
  await tester.pumpWidget(
    AppPreferencesScope(
      preferences: preferences,
      child: Builder(
        builder: (context) {
          final settings = AppPreferences.of(context)!;
          return MaterialApp(
            locale: Locale(settings.language),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationDelegates,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.dark ? ThemeMode.dark : ThemeMode.light,
            home: MenuPage(repository: repository, totalLikes: totalLikes),
          );
        },
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('menu menampilkan semua item', (tester) async {
    await pumpMenu(tester, FakePlaceRepository());

    expect(find.widgetWithText(AppBar, 'Pengaturan'), findsOneWidget);
    for (final label in [
      'Notifikasi',
      'Panduan Badge',
      'Aktivitas',
      'Izin Aplikasi',
      'Area jelajah',
      'Bahasa',
      'Mode Gelap',
      'Pusat Bantuan',
      'Tentang',
      'Keluar',
    ]) {
      expect(
        find.descendant(of: find.byType(ListView), matching: find.text(label)),
        findsOneWidget,
      );
    }
  });

  testWidgets('Pengaturan membuka Pusat Bantuan dan bisa kembali', (
    tester,
  ) async {
    await pumpMenu(tester, FakePlaceRepository());

    final help = find.text('Pusat Bantuan');
    await tester.ensureVisible(help);
    await tester.tap(help);
    await tester.pumpAndSettle();
    expect(find.byType(HelpCenterPage), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Pengaturan'), findsOneWidget);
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
    expect(find.text('130 like · Level tertinggi'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      1,
    );
  });

  testWidgets('mode gelap dan pilihan bahasa tersimpan di perangkat', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    await pumpMenu(tester, FakePlaceRepository(), preferences: preferences);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mode Gelap'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(MenuPage))).brightness,
      Brightness.dark,
    );
    expect(AppPreferences(store).dark, isTrue);

    await tester.tap(find.text('Bahasa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
    expect(AppPreferences(store).language, 'en');
    expect(AppPreferences(store).voiceLanguage, 'id');
  });

  testWidgets('preferensi area jelajah bisa diubah dari pengaturan', (
    tester,
  ) async {
    final store = await SharedPreferences.getInstance();
    await store.setString('app_language', 'id');
    final preferences = AppPreferences(store);
    await pumpMenu(tester, FakePlaceRepository(), preferences: preferences);

    await tester.tap(find.text('Area jelajah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sekitar saya'));
    await tester.pumpAndSettle();
    expect(preferences.browseLocation.scope, BrowseLocationScope.nearby);
    expect(AppPreferences(store).browseLocation.radiusKm, 25);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '25 km'),
    );
    final scheme = Theme.of(tester.element(find.byType(MenuPage))).colorScheme;
    expect(chip.selectedColor, scheme.primary);
    expect(chip.checkmarkColor, scheme.onPrimary);
  });

  testWidgets('pakai wilayah ini menutup sheet area jelajah', (tester) async {
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    addTearDown(preferences.dispose);
    await pumpMenu(tester, FakePlaceRepository(), preferences: preferences);

    await tester.tap(find.text('Area jelajah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih wilayah'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'DKI Jakarta'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(ListTile, 'Kota Administrasi Jakarta Selatan'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pakai wilayah ini'));
    await tester.pumpAndSettle();

    expect(preferences.browseLocation.areaCode, '31.74');
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Sekitar saya'), findsNothing);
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
