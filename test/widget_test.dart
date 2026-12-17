import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/config/app_preferences.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/profile/profile_page.dart';
import 'package:hci_flutter/features/shell/dock_shell.dart';
import 'package:hci_flutter/main.dart';

import 'fakes/fake_place_repository.dart';

void main() {
  setUp(() {
    // Tab Buat Postingan membuka kamera. Di test, izin dianggap diberikan dan
    // perangkat dianggap tanpa kamera supaya tidak ada platform call nyata.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => switch (call.method) {
        'requestPermissions' => <int, int>{1: 1},
        'checkPermissionStatus' => 1,
        _ => null,
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/camera'),
      (call) async => <Map<dynamic, dynamic>>[],
    );
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/camera'),
      null,
    );
  });

  Future<void> pumpShell(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light,
        home: DockShell(
          placeRepository: FakePlaceRepository(posts: [samplePost]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder dockItem(int index) => find.byKey(ValueKey('dock-item-$index'));

  ShapeDecoration dockItemDecoration(WidgetTester tester, int index) =>
      tester
              .widget<Ink>(
                find.descendant(
                  of: dockItem(index),
                  matching: find.byType(Ink),
                ),
              )
              .decoration!
          as ShapeDecoration;

  Material dockSurface(WidgetTester tester) {
    final shell = tester.widget<Scaffold>(find.byType(Scaffold).first);
    return tester.widget<Material>(
      find.descendant(
        of: find.byWidget(shell.bottomNavigationBar!),
        matching: find.byType(Material),
      ),
    );
  }

  testWidgets('Dock switches the active tab', (WidgetTester tester) async {
    await pumpShell(tester);

    IndexedStack shell() =>
        tester.widget<IndexedStack>(find.byType(IndexedStack));

    expect(shell().index, 0);

    await tester.tap(find.byKey(const ValueKey('dock-item-1')));
    await tester.pumpAndSettle();
    expect(shell().index, 1);
    expect(find.text('Jelajahi'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dock-item-3')));
    await tester.pumpAndSettle();
    expect(shell().index, 3);

    await tester.tap(find.byKey(const ValueKey('dock-item-2')));
    await tester.pumpAndSettle();
    expect(shell().index, 2);

    await tester.tap(find.byKey(const ValueKey('dock-item-0')));
    await tester.pumpAndSettle();
    expect(shell().index, 0);
  });

  testWidgets('dock terang sejajar dan memakai warna aktif yang sama', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpShell(tester);
    final colors = AppTheme.light.colorScheme;
    final surface = dockSurface(tester);
    expect(tester.getRect(find.byWidget(surface)).bottom, 720);
    final outline = surface.shape! as StadiumBorder;
    expect(surface.color, Colors.white);
    expect(outline.side.color, colors.outlineVariant);
    expect(outline.side.width, 1);

    Icon icon(int index) => tester.widget<Icon>(
      find.descendant(of: dockItem(index), matching: find.byType(Icon)),
    );

    final center = tester.getCenter(dockItem(2));
    for (var index = 0; index < 5; index++) {
      expect(tester.getCenter(dockItem(index)).dy, center.dy);
      expect(tester.getSize(dockItem(index)).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(dockItem(index)).height, 48);
    }
    expect(dockItemDecoration(tester, 0).shape, isA<StadiumBorder>());
    expect(dockItemDecoration(tester, 0).color, colors.primary);
    expect(icon(0).color, colors.onPrimary);
    final plusOutline = dockItemDecoration(tester, 2).shape as StadiumBorder;
    expect(plusOutline.side, BorderSide.none);

    await tester.tap(dockItem(2));
    await tester.pumpAndSettle();
    final plus = dockItemDecoration(tester, 2);
    expect(plus.color, colors.primary);
    expect(plus.shape, plusOutline);
    expect(icon(2).color, colors.onPrimary);
    expect(tester.getCenter(dockItem(2)), center);
    expect(tester.widget<Semantics>(dockItem(2)).properties.selected, isTrue);
  });

  testWidgets('dock gelap memakai kapsul dan warna pilihan tema', (
    tester,
  ) async {
    final theme = AppTheme.dark;
    await pumpShell(tester, theme: theme);
    final scheme = theme.colorScheme;
    final surface = dockSurface(tester);
    expect(surface.color, scheme.surface);
    expect(surface.shape, isA<StadiumBorder>());
    expect(surface.elevation, 0);
    expect(dockItemDecoration(tester, 0).color, scheme.primaryContainer);
    final plusOutline = dockItemDecoration(tester, 2).shape as StadiumBorder;
    expect(plusOutline.side, BorderSide.none);

    await tester.tap(dockItem(2));
    await tester.pumpAndSettle();
    expect(dockItemDecoration(tester, 2).color, scheme.primaryContainer);
    expect(dockItemDecoration(tester, 2).shape, plusOutline);
  });

  testWidgets('dock kembali saat keyboard ditutup', (tester) async {
    final dock = find.byKey(const ValueKey('dock-item-1'));
    addTearDown(tester.view.resetViewInsets);
    await pumpShell(tester);
    expect(dock, findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pump();
    expect(dock, findsNothing);
    tester.view.resetViewInsets();
    await tester.pump();
    expect(dock, findsOneWidget);
  });

  testWidgets('tab Profil membuka halaman profil', (WidgetTester tester) async {
    await pumpShell(tester);

    await tester.tap(find.byKey(const ValueKey('dock-item-4')));
    await tester.pump();

    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 4);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('@dinda.p'), findsOneWidget);
    expect(find.text('Edit profil'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsOneWidget);
  });

  testWidgets('tanpa konfigurasi Supabase tampil pesan', (tester) async {
    final preferences = AppPreferences();
    addTearDown(preferences.dispose);
    await preferences.setOnboardingStep(OnboardingStep.complete);
    await tester.pumpWidget(RangkulApp(preferences: preferences));
    await tester.pumpAndSettle();

    expect(find.textContaining('Supabase belum dikonfigurasi'), findsOneWidget);
  });

  testWidgets('tema langsung berpindah di frame pertama', (tester) async {
    final preferences = AppPreferences();
    addTearDown(preferences.dispose);
    await preferences.setOnboardingStep(OnboardingStep.complete);
    await tester.pumpWidget(RangkulApp(preferences: preferences));
    await tester.pumpAndSettle();
    final content = find.textContaining('Supabase belum dikonfigurasi');
    expect(Theme.of(tester.element(content)).brightness, Brightness.light);

    await preferences.setDark(true);
    await tester.pump();
    expect(Theme.of(tester.element(content)).brightness, Brightness.dark);

    await preferences.setDark(false);
    await tester.pump();
    expect(Theme.of(tester.element(content)).brightness, Brightness.light);
  });
}
