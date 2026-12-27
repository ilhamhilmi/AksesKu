import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hci_flutter/core/config/app_preferences.dart';
import 'package:hci_flutter/core/config/browse_location.dart';
import 'package:hci_flutter/core/location/location_service.dart';
import 'package:hci_flutter/features/auth/login_page.dart';
import 'package:hci_flutter/features/onboarding/onboarding_art.dart';
import 'package:hci_flutter/features/shell/dock_shell.dart';
import 'package:hci_flutter/main.dart';
import 'package:hci_flutter/widgets/living_blob.dart';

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

class _FakeLocationService implements LocationService {
  _FakeLocationService(this.access);

  LocationAccess access;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<LocationAccess> checkAccess({bool request = false}) async {
    if (request) requests++;
    return access;
  }

  @override
  Future<void> ensurePermission() async {}

  @override
  Future<void> openAppSettings() async {
    settingsOpened++;
  }

  @override
  Future<LocationFix> readCurrentPosition() => throw UnimplementedError();

  @override
  Stream<LocationFix> watchPosition() => const Stream.empty();
}

Future<void> settle(WidgetTester tester) async {
  // Onboarding blob beranimasi terus, jadi jangan pakai pumpAndSettle.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  testWidgets('blob onboarding beranimasi di ketiga langkah', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final step in OnboardingStep.values.take(3))
                  OnboardingArt(step: step),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(LivingBlob), findsNWidgets(3));
    expect(
      find.descendant(
        of: find.byType(OnboardingArt),
        matching: find.byType(SlideTransition),
      ),
      findsNWidgets(3),
    );
    final slide = tester
        .widgetList<SlideTransition>(
          find.descendant(
            of: find.byType(OnboardingArt),
            matching: find.byType(SlideTransition),
          ),
        )
        .first;
    final before = slide.position.value;
    final sticker = find
        .descendant(
          of: find.byType(OnboardingArt),
          matching: find.byType(Transform),
        )
        .first;
    final stickerBefore = tester
        .widget<Transform>(sticker)
        .transform
        .getTranslation()
        .y;
    await tester.pump(const Duration(milliseconds: 700));
    expect(slide.position.value, isNot(before));
    expect(
      tester.widget<Transform>(sticker).transform.getTranslation().y,
      isNot(stickerBefore),
    );
  });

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
      await settle(tester);
      return preferences;
    }

    await openApp();
    expect(find.text('Selamat datang di AksesKu'), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Selanjutnya'));
    await settle(tester);
    expect(find.text('Atur tampilanmu'), findsOneWidget);

    await tester.tap(find.text('English (US)'));
    await settle(tester);
    expect(find.text('Make it yours'), findsOneWidget);
    await tester.tap(find.text('Dark Mode'));
    await settle(tester);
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
    await settle(tester);

    await tester.ensureVisible(find.text('Near me'));
    await settle(tester);
    await tester.tap(find.text('Near me'));
    await settle(tester);
    await tester.ensureVisible(find.text('100 km'));
    await settle(tester);
    await tester.tap(find.text('100 km'));
    await settle(tester);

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
    await settle(tester);
    expect(find.byType(LoginPage), findsOneWidget);

    final completed = await openApp();
    expect(completed.onboardingStep, OnboardingStep.complete);
    expect(completed.browseLocation.radiusKm, 100);
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('Welcome to AksesKu'), findsOneWidget);
    expect(completed.onboardingStep, OnboardingStep.welcome);
    expect(completed.browseLocation.radiusKm, 100);
    expect(completed.dark, isTrue);

    for (final label in ['Next', 'Next', 'Start now']) {
      await tester.tap(find.widgetWithText(TextButton, label));
      await settle(tester);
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
    await settle(tester);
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
    await settle(tester);

    final pager = find.byType(PageView);
    final controller = tester.widget<PageView>(pager).controller!;
    final previous = find.widgetWithText(TextButton, 'Sebelumnya');
    expect(tester.widget<TextButton>(previous).onPressed, isNull);
    await tester.tap(find.widgetWithText(TextButton, 'Selanjutnya'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.page, allOf(greaterThan(0), lessThan(1)));
    await settle(tester);
    expect(preferences.onboardingStep, OnboardingStep.appearance);

    await tester.tap(previous);
    await settle(tester);
    expect(preferences.onboardingStep, OnboardingStep.welcome);
    await tester.drag(pager, const Offset(-280, 0));
    await settle(tester);
    expect(preferences.onboardingStep, OnboardingStep.appearance);

    await tester.drag(pager, const Offset(280, 0));
    await settle(tester);
    expect(preferences.onboardingStep, OnboardingStep.welcome);
    await tester.drag(pager, const Offset(-280, 0));
    await settle(tester);
    expect(preferences.onboardingStep, OnboardingStep.appearance);

    await tester.tap(find.widgetWithText(TextButton, 'Lewati'));
    await settle(tester);
    expect(preferences.onboardingStep, OnboardingStep.complete);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('izin lokasi diminta otomatis saat masuk langkah 3', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_step': 'appearance'});
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    addTearDown(preferences.dispose);
    final location = _FakeLocationService(LocationAccess.granted);
    final client = _TestClient();
    addTearDown(client.auth.changes.close);

    await tester.pumpWidget(
      RangkulApp(
        client: client,
        preferences: preferences,
        locationService: location,
      ),
    );
    await settle(tester);
    expect(location.requests, 0);

    await tester.tap(find.widgetWithText(TextButton, 'Selanjutnya'));
    await settle(tester);

    expect(preferences.onboardingStep, OnboardingStep.location);
    expect(location.requests, 1);
    expect(
      find.text(
        'Akses lokasi ditolak. Izinkan lokasi untuk aplikasi ini, lalu coba lagi.',
      ),
      findsNothing,
    );
  });

  testWidgets('izin lokasi ditolak menampilkan pesan dan bisa coba lagi', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_step': 'location'});
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    addTearDown(preferences.dispose);
    final location = _FakeLocationService(LocationAccess.requestable);
    final client = _TestClient();
    addTearDown(client.auth.changes.close);

    await tester.pumpWidget(
      RangkulApp(
        client: client,
        preferences: preferences,
        locationService: location,
      ),
    );
    await settle(tester);

    expect(location.requests, 1);
    expect(
      find.text(
        'Akses lokasi ditolak. Izinkan lokasi untuk aplikasi ini, lalu coba lagi.',
      ),
      findsOneWidget,
    );

    final retry = find.widgetWithText(TextButton, 'Coba lagi');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await settle(tester);
    expect(location.requests, 2);
  });

  testWidgets('izin lokasi ditolak permanen membuka pengaturan', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_step': 'location'});
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    addTearDown(preferences.dispose);
    final location = _FakeLocationService(LocationAccess.blocked);
    final client = _TestClient();
    addTearDown(client.auth.changes.close);

    await tester.pumpWidget(
      RangkulApp(
        client: client,
        preferences: preferences,
        locationService: location,
      ),
    );
    await settle(tester);

    expect(location.requests, 1);
    expect(
      find.text(
        'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan aplikasi, lalu coba lagi.',
      ),
      findsOneWidget,
    );

    final openSettings = find.widgetWithText(TextButton, 'Buka pengaturan');
    await tester.ensureVisible(openSettings);
    await tester.tap(openSettings);
    await settle(tester);
    expect(location.settingsOpened, 1);
  });

  testWidgets('pemilih wilayah menyimpan pilihan di tiap tingkat', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_step': 'location'});
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    addTearDown(preferences.dispose);
    await tester.pumpWidget(RangkulApp(preferences: preferences));
    await settle(tester);

    Finder areaOption(String name) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(ListTile, name),
    );

    Future<void> openPicker() async {
      final choose = find.widgetWithText(ListTile, 'Pilih wilayah');
      await tester.ensureVisible(choose);
      await settle(tester);
      await tester.tap(choose);
      await settle(tester);
    }

    Future<void> select(String name, String code) async {
      await tester.tap(areaOption(name));
      await settle(tester);
      await tester.tap(find.text('Pakai wilayah ini'));
      await settle(tester);
      expect(AppPreferences(store).browseLocation.areaCode, code);
    }

    await openPicker();
    expect(areaOption('Sumatera'), findsOneWidget);
    expect(areaOption('DI Yogyakarta'), findsOneWidget);
    expect(areaOption('DKI Jakarta'), findsOneWidget);
    await select('Jawa', 'jawa');

    await openPicker();
    await tester.tap(areaOption('Jawa'));
    await settle(tester);
    expect(areaOption('DI Yogyakarta'), findsNothing);
    expect(areaOption('DKI Jakarta'), findsNothing);
    await select('Jawa Barat', '32');

    await openPicker();
    await tester.tap(areaOption('Jawa'));
    await settle(tester);
    await tester.tap(areaOption('Jawa Barat'));
    await settle(tester);
    await tester.scrollUntilVisible(
      areaOption('Kabupaten Bogor'),
      120,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await settle(tester);
    await select('Kabupaten Bogor', '32.01');
    expect(find.text('Kabupaten Bogor'), findsOneWidget);
  });

  testWidgets('pencarian wilayah menampilkan opsi dan menyimpan pilihan', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_step': 'location'});
    final store = await SharedPreferences.getInstance();
    final preferences = AppPreferences(store);
    addTearDown(preferences.dispose);
    await tester.pumpWidget(RangkulApp(preferences: preferences));
    await settle(tester);

    Finder areaOption(String name) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(ListTile, name),
    );

    final choose = find.widgetWithText(ListTile, 'Pilih wilayah');
    await tester.ensureVisible(choose);
    await settle(tester);
    await tester.tap(choose);
    await settle(tester);

    expect(areaOption('DI Yogyakarta'), findsOneWidget);
    await tester.tap(areaOption('DI Yogyakarta'));
    await settle(tester);
    await tester.tap(find.text('Pakai wilayah ini'));
    await settle(tester);
    expect(AppPreferences(store).browseLocation.areaCode, '34');

    await tester.tap(choose);
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'bogor');
    await settle(tester);
    expect(areaOption('Kabupaten Bogor'), findsOneWidget);
    expect(areaOption('Kota Bogor'), findsOneWidget);
    expect(areaOption('Sumatera'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await settle(tester);
    expect(find.text('Wilayah tidak ditemukan.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'jakarta selatan');
    await settle(tester);
    await tester.tap(areaOption('Kota Administrasi Jakarta Selatan'));
    await settle(tester);
    await tester.tap(find.text('Pakai wilayah ini'));
    await settle(tester);
    expect(AppPreferences(store).browseLocation.areaCode, '31.74');
    expect(find.byType(BottomSheet), findsNothing);
  });
}
