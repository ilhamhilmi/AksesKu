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
    await tester.tap(find.widgetWithText(FilledButton, 'Selanjutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Atur tampilanmu'), findsOneWidget);

    await tester.tap(find.text('English (US)'));
    await tester.pumpAndSettle();
    expect(find.text('Make it yours'), findsOneWidget);
    await tester.tap(find.text('Dark Mode'));
    await tester.pumpAndSettle();
    final next = find.widgetWithText(FilledButton, 'Next');
    expect(Theme.of(tester.element(next)).brightness, Brightness.dark);
    expect(tester.getSize(next).width, greaterThan(340));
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

    await tester.tap(find.widgetWithText(FilledButton, 'Continue to sign in'));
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

    for (final label in ['Next', 'Next', 'Continue to sign in']) {
      await tester.tap(find.widgetWithText(FilledButton, label));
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
