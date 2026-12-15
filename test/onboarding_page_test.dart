import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hci_flutter/core/config/app_preferences.dart';
import 'package:hci_flutter/core/config/browse_location.dart';
import 'package:hci_flutter/features/auth/login_page.dart';
import 'package:hci_flutter/features/shell/dock_shell.dart';
import 'package:hci_flutter/main.dart';

class _TestAuth extends Fake implements GoTrueClient {
  final changes = StreamController<AuthState>.broadcast();

  @override
  Session? currentSession;

  @override
  Stream<AuthState> get onAuthStateChange => changes.stream;
}

class _TestClient extends Fake implements SupabaseClient {
  @override
  final _TestAuth auth = _TestAuth();
}

void main() {
  testWidgets('onboarding melanjutkan langkah dan preferensi sebelum login', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final client = _TestClient();
    addTearDown(client.auth.changes.close);

    Future<AppPreferences> openApp() async {
      await tester.pumpWidget(const SizedBox.shrink());
      final preferences = AppPreferences(store);
      addTearDown(preferences.dispose);
      await tester.pumpWidget(
        RangkulApp(client: client, preferences: preferences),
      );
      await tester.pumpAndSettle();
      return preferences;
    }

    await openApp();
    expect(find.text('Selamat datang di AksesKu'), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Selanjutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Atur tampilanmu'), findsOneWidget);

    await tester.tap(find.text('English (US)'));
    await tester.pumpAndSettle();
    expect(find.text('Make it yours'), findsOneWidget);
    await tester.tap(find.text('Dark Mode'));
    await tester.pumpAndSettle();
    final next = find.widgetWithText(TextButton, 'Next');
    expect(Theme.of(tester.element(next)).brightness, Brightness.dark);
    final skip = find.widgetWithText(TextButton, 'Skip');
    final previous = find.widgetWithText(TextButton, 'Previous');
    final middleDot = find.byTooltip('Step 2 of 3');
    expect(tester.getCenter(middleDot).dx, closeTo(195, 0.01));
    expect(tester.getCenter(skip).dy, lessThan(tester.getCenter(middleDot).dy));
    expect(
      tester.getCenter(skip).dx,
      greaterThan(tester.getCenter(middleDot).dx),
    );
    expect(tester.getCenter(previous).dy, tester.getCenter(next).dy);
    expect(
      tester.getCenter(previous).dx,
      lessThan(tester.getCenter(middleDot).dx),
    );
    expect(
      tester.getCenter(next).dx,
      greaterThan(tester.getCenter(middleDot).dx),
    );
    expect(
      tester.getTopLeft(next).dy,
      greaterThan(tester.getBottomRight(find.byType(SwitchListTile)).dy),
    );
    await tester.tap(next);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Near me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Near me'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('100 km'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100 km'));
    await tester.pumpAndSettle();

    final resumed = await openApp();
    expect(resumed.onboardingStep, OnboardingStep.location);
    expect(resumed.language, 'en');
    expect(resumed.dark, isTrue);
    expect(resumed.browseLocation.scope, BrowseLocationScope.nearby);
    expect(resumed.browseLocation.radiusKm, 100);
    expect(find.text('Choose where to explore'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '100 km'))
          .selected,
      isTrue,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Start now'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    final completed = await openApp();
    expect(completed.onboardingStep, OnboardingStep.complete);
    expect(completed.browseLocation.radiusKm, 100);
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to AksesKu'), findsOneWidget);
    expect(completed.onboardingStep, OnboardingStep.welcome);
    expect(completed.browseLocation.radiusKm, 100);
    expect(completed.dark, isTrue);

    for (final label in ['Next', 'Next', 'Start now']) {
      await tester.tap(find.widgetWithText(TextButton, label));
      await tester.pumpAndSettle();
    }
    expect(find.byType(LoginPage), findsOneWidget);

    final session = Session(
      accessToken: 'test',
      tokenType: 'bearer',
      user: const User(
        id: 'test-user',
        appMetadata: {},
        userMetadata: null,
        aud: 'authenticated',
        createdAt: '2026-12-15',
      ),
    );
    client.auth.currentSession = session;
    client.auth.changes.add(AuthState(AuthChangeEvent.signedIn, session));
    await tester.pumpAndSettle();
    expect(find.byType(DockShell), findsOneWidget);
  });

  testWidgets('onboarding bisa digeser dua arah dan dilewati', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = _TestClient();
    addTearDown(client.auth.changes.close);
    final preferences = AppPreferences();
    addTearDown(preferences.dispose);
    await tester.pumpWidget(
      RangkulApp(client: client, preferences: preferences),
    );
    await tester.pumpAndSettle();

    final pager = find.byType(PageView);
    final controller = tester.widget<PageView>(pager).controller!;
    final previous = find.widgetWithText(TextButton, 'Sebelumnya');
    expect(tester.widget<TextButton>(previous).onPressed, isNull);
    await tester.tap(find.widgetWithText(TextButton, 'Selanjutnya'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.page, allOf(greaterThan(0), lessThan(1)));
    await tester.pumpAndSettle();
    expect(preferences.onboardingStep, OnboardingStep.appearance);

    await tester.tap(previous);
    await tester.pumpAndSettle();
    expect(preferences.onboardingStep, OnboardingStep.welcome);
    await tester.drag(pager, const Offset(-280, 0));
    await tester.pumpAndSettle();
    expect(preferences.onboardingStep, OnboardingStep.appearance);

    await tester.drag(pager, const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(preferences.onboardingStep, OnboardingStep.welcome);
    await tester.drag(pager, const Offset(-280, 0));
    await tester.pumpAndSettle();
    expect(preferences.onboardingStep, OnboardingStep.appearance);

    await tester.tap(find.widgetWithText(TextButton, 'Lewati'));
    await tester.pumpAndSettle();
    expect(preferences.onboardingStep, OnboardingStep.complete);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('pemilih wilayah menyimpan pilihan di tiap tingkat', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_step': 'location'});
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    addTearDown(preferences.dispose);
    await tester.pumpWidget(RangkulApp(preferences: preferences));
    await tester.pumpAndSettle();

    Finder areaOption(String name) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(ListTile, name),
    );

    Future<void> openPicker() async {
      final choose = find.widgetWithText(ListTile, 'Pilih wilayah');
      await tester.ensureVisible(choose);
      await tester.pumpAndSettle();
      await tester.tap(choose);
      await tester.pumpAndSettle();
    }

    Future<void> select(String name, String code) async {
      await tester.tap(areaOption(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pakai wilayah ini'));
      await tester.pumpAndSettle();
      expect(AppPreferences(store).browseLocation.areaCode, code);
    }

    await openPicker();
    expect(areaOption('Sumatera'), findsOneWidget);
    await select('Jawa', 'jawa');

    await openPicker();
    await tester.tap(areaOption('Jawa'));
    await tester.pumpAndSettle();
    await select('DI Yogyakarta', '34');

    await openPicker();
    await tester.tap(areaOption('Jawa'));
    await tester.pumpAndSettle();
    await tester.tap(areaOption('Jawa Barat'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      areaOption('Kabupaten Bogor'),
      120,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await select('Kabupaten Bogor', '32.01');
    expect(find.text('Kabupaten Bogor'), findsOneWidget);
  });
}
