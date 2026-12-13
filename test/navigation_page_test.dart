import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/config/app_preferences.dart';
import 'package:hci_flutter/core/location/heading_service.dart';
import 'package:hci_flutter/core/location/location_service.dart';
import 'package:hci_flutter/core/map/osrm_client.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/navigation/navigation_page.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/route.dart';
import 'package:hci_flutter/widgets/living_blob.dart';

const _origin = Coordinate(latitude: -6.210000, longitude: 106.900000);
const _destinationCoordinate = Coordinate(
  latitude: -6.221655,
  longitude: 106.907398,
);
const _destination = RouteDestination(
  label: 'Masjid Istiqomah',
  coordinate: _destinationCoordinate,
);

const _route = WalkingRoute(
  distanceMeters: 1700,
  durationSeconds: 1200,
  geometry: [
    _origin,
    Coordinate(latitude: -6.215000, longitude: 106.904000),
    _destinationCoordinate,
  ],
  steps: [
    RouteStep(
      instruction: 'Mulai perjalanan di Jalan Melati.',
      englishInstruction: 'Start on Jalan Melati.',
      distanceMeters: 500,
      maneuver: 'depart',
      location: _origin,
    ),
    RouteStep(
      instruction: 'Belok kiri ke Jalan Mawar.',
      distanceMeters: 1200,
      maneuver: 'turn',
    ),
    RouteStep(
      instruction: 'Tiba di tujuan.',
      distanceMeters: 0,
      maneuver: 'arrive',
    ),
  ],
);

class _FakeLocationService extends Fake implements LocationService {
  _FakeLocationService({this.error, this.fixes = const []});

  final String? error;
  final List<LocationFix> fixes;

  @override
  Future<void> ensurePermission() async {
    final message = error;
    if (message != null) throw LocationException(message);
  }

  @override
  Future<void> openAppSettings() async {}

  @override
  Stream<LocationFix> watchPosition() => Stream.fromIterable(fixes);
}

class _FakeOsrmClient extends OsrmClient {
  _FakeOsrmClient(this.route);

  final WalkingRoute? route;
  int calls = 0;

  @override
  Future<WalkingRoute?> fetchRoute({
    required Coordinate origin,
    required RouteDestination destination,
  }) async {
    calls += 1;
    return route;
  }
}

class _FakeHeadingService implements HeadingService {
  final _controller = StreamController<double>.broadcast();

  void emit(double heading) => _controller.add(heading);

  @override
  Stream<double> get headings => _controller.stream;

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

Future<void> pumpNavigation(
  WidgetTester tester, {
  required LocationService locationService,
  required OsrmClient osrmClient,
  HeadingService? headingService,
  AppPreferences? preferences,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    AppPreferencesScope(
      preferences: preferences ?? AppPreferences(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: NavigationPage(
          destination: _destination,
          category: PlaceCategory.ibadah,
          locationService: locationService,
          osrmClient: osrmClient,
          headingService: headingService ?? _FakeHeadingService(),
        ),
      ),
    ),
  );
}

/// Beri waktu aliran lokasi dan request rute selesai.
Future<void> settleNavigation(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(); // Dialog dijadwalkan setelah frame pertama halaman.
  await tester.pump(const Duration(seconds: 5));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('bahasa suara EN tidak mengubah bahasa tampilan navigasi', (
    tester,
  ) async {
    final preferences = AppPreferences();
    final calls = <MethodCall>[];
    const channel = MethodChannel('flutter_tts');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'isLanguageAvailable' ? true : 1;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await pumpNavigation(
      tester,
      preferences: preferences,
      locationService: _FakeLocationService(
        fixes: const [LocationFix(coordinate: _origin, accuracyMeters: 8)],
      ),
      osrmClient: _FakeOsrmClient(_route),
    );
    await settleNavigation(tester);
    expect(find.text('Bahasa Suara Panduan').hitTestable(), findsOneWidget);

    await tester.tap(find.text('Panduan suara'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('EN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(preferences.voiceLanguage, 'en');
    expect(preferences.language, 'id');
    expect(
      find.text('Mulai perjalanan di Jalan Melati.').hitTestable(),
      findsOneWidget,
    );
    expect(
      calls
          .where((call) => call.method == 'setLanguage')
          .map((call) => call.arguments),
      ['id-ID', 'en-US'],
    );
    expect(
      calls
          .where((call) => call.method == 'speak')
          .map((call) => call.arguments),
      ['Mulai perjalanan di Jalan Melati.', 'Start on Jalan Melati.'],
    );
  });

  testWidgets('pemberitahuan rute ditutup otomatis setelah lima detik', (
    tester,
  ) async {
    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(error: 'Lokasi tidak tersedia'),
      osrmClient: _FakeOsrmClient(null),
    );
    await tester.pump();
    expect(find.text('Menutup dalam 5 detik'), findsOneWidget);
    expect(
      find.textContaining('Harap tetap berhati-hati di jalan.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Menutup dalam 1 detik'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Navigasi'), findsOneWidget);
  });

  testWidgets('panel ringkas menampilkan ringkasan sampai switch suara', (
    tester,
  ) async {
    final osrm = _FakeOsrmClient(_route);

    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(
        fixes: const [LocationFix(coordinate: _origin, accuracyMeters: 8)],
      ),
      osrmClient: osrm,
    );
    await settleNavigation(tester);

    expect(osrm.calls, greaterThanOrEqualTo(1));
    expect(find.text('Navigasi'), findsOneWidget);
    expect(find.text('Masjid Istiqomah'), findsOneWidget);

    // Langkah aktif tampil di kartu manuver.
    expect(
      find.text('Mulai perjalanan di Jalan Melati.').hitTestable(),
      findsOneWidget,
    );

    expect(find.text('Jarak tersisa').hitTestable(), findsOneWidget);
    expect(find.textContaining('km'), findsWidgets);
    expect(find.text('Estimasi').hitTestable(), findsOneWidget);
    expect(find.textContaining('menit'), findsWidgets);
    expect(find.text('Panduan suara').hitTestable(), findsOneWidget);

    // Switch suara harus terlihat penuh tanpa membuka panel.
    final voiceBottom = tester.getRect(find.text('Panduan suara')).bottom;
    expect(voiceBottom, lessThan(844));

    // Petunjuk arah dan atribusi masih tersembunyi di panel ringkas.
    expect(find.text('Petunjuk arah').hitTestable(), findsNothing);
    expect(find.text('Belok kiri ke Jalan Mawar.').hitTestable(), findsNothing);
    expect(find.textContaining('OpenStreetMap').hitTestable(), findsNothing);

    // Tombol kompas tersedia meski panel tertutup.
    expect(find.byIcon(Icons.explore_rounded), findsOneWidget);
  });

  testWidgets('ketuk strip berpindah peek, ringkas, dan penuh', (tester) async {
    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(
        fixes: const [LocationFix(coordinate: _origin, accuracyMeters: 8)],
      ),
      osrmClient: _FakeOsrmClient(_route),
    );
    await settleNavigation(tester);

    final handle = find.byKey(const ValueKey('navigation-sheet-handle'));

    // Ringkas -> penuh.
    await tester.tap(handle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Petunjuk arah').hitTestable(), findsOneWidget);
    expect(
      find.text('Belok kiri ke Jalan Mawar.').hitTestable(),
      findsOneWidget,
    );
    expect(find.text('Tiba di tujuan.').hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.textContaining('OpenStreetMap'));
    await tester.pumpAndSettle();
    expect(find.textContaining('OpenStreetMap').hitTestable(), findsOneWidget);

    // Penuh -> peek: hanya judul dan kartu manuver.
    await tester.tap(handle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Petunjuk arah').hitTestable(), findsNothing);
    expect(find.textContaining('OpenStreetMap').hitTestable(), findsNothing);
    expect(find.text('Panduan suara').hitTestable(), findsNothing);
    expect(find.text('Jarak tersisa').hitTestable(), findsNothing);
    expect(find.text('Navigasi live').hitTestable(), findsOneWidget);
    expect(
      find.text('Mulai perjalanan di Jalan Melati.').hitTestable(),
      findsOneWidget,
    );

    // Peek -> ringkas.
    await tester.tap(handle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Panduan suara').hitTestable(), findsOneWidget);
    expect(find.text('Jarak tersisa').hitTestable(), findsOneWidget);
    expect(find.text('Petunjuk arah').hitTestable(), findsNothing);
  });

  testWidgets('geser strip jauh ke atas membuka semua langkah', (tester) async {
    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(
        fixes: const [LocationFix(coordinate: _origin, accuracyMeters: 8)],
      ),
      osrmClient: _FakeOsrmClient(_route),
    );
    await settleNavigation(tester);

    await tester.drag(
      find.byKey(const ValueKey('navigation-sheet-handle')),
      const Offset(0, -400),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Petunjuk arah').hitTestable(), findsOneWidget);
  });

  testWidgets('geser strip turun dari penuh berhenti di anchor terdekat', (
    tester,
  ) async {
    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(
        fixes: const [LocationFix(coordinate: _origin, accuracyMeters: 8)],
      ),
      osrmClient: _FakeOsrmClient(_route),
    );
    await settleNavigation(tester);

    final handle = find.byKey(const ValueKey('navigation-sheet-handle'));

    await tester.drag(handle, const Offset(0, -400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Petunjuk arah').hitTestable(), findsOneWidget);

    // Turun sebagian: jarak terdekat adalah anchor ringkas, bukan peek.
    await tester.drag(handle, const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Petunjuk arah').hitTestable(), findsNothing);
    expect(find.text('Panduan suara').hitTestable(), findsOneWidget);
  });

  testWidgets('tombol kompas beralih mode arah jalan dan utara', (
    tester,
  ) async {
    final heading = _FakeHeadingService();

    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(
        fixes: const [LocationFix(coordinate: _origin, accuracyMeters: 8)],
      ),
      osrmClient: _FakeOsrmClient(_route),
      headingService: heading,
    );
    await settleNavigation(tester);

    heading.emit(90);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.bySemanticsLabel('Mode arah jalan aktif. Ketuk untuk mode utara.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.explore_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.bySemanticsLabel(
        'Mode utara aktif. Ketuk untuk mengikuti arah jalan.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('izin lokasi ditolak menampilkan pesan dan tombol coba lagi', (
    tester,
  ) async {
    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(
        error: 'Akses lokasi ditolak. Izinkan lokasi untuk aplikasi ini.',
      ),
      osrmClient: _FakeOsrmClient(_route),
    );
    await settleNavigation(tester);

    expect(find.textContaining('Akses lokasi ditolak'), findsOneWidget);
    expect(find.text('Coba baca lokasi lagi'), findsOneWidget);
    expect(find.text('Buka pengaturan'), findsOneWidget);
    expect(find.text('Lokasi tidak aktif'), findsOneWidget);
  });

  for (final (label, coordinate, accuracy, arrived) in [
    ('masih jauh', _origin, 8.0, false),
    ('akurasi rendah', _destinationCoordinate, 50.0, false),
    ('sudah dekat', _destinationCoordinate, 8.0, true),
  ]) {
    testWidgets('maskot tiba saat $label', (tester) async {
      final route = WalkingRoute(
        distanceMeters: _route.distanceMeters,
        durationSeconds: _route.durationSeconds,
        geometry: _route.geometry,
        steps: [
          _route.steps.first,
          const RouteStep(
            instruction: 'Tiba di tujuan.',
            distanceMeters: 0,
            maneuver: 'arrive',
            location: _destinationCoordinate,
          ),
        ],
      );
      await pumpNavigation(
        tester,
        locationService: _FakeLocationService(
          fixes: [
            LocationFix(coordinate: coordinate, accuracyMeters: accuracy),
          ],
        ),
        osrmClient: _FakeOsrmClient(route),
      );
      await settleNavigation(tester);

      expect(find.text('Tiba di tujuan.').hitTestable(), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is LivingBlob && widget.state == LivingBlobState.arrival,
        ),
        arrived ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('rute gagal menampilkan tombol hitung ulang', (tester) async {
    await pumpNavigation(
      tester,
      locationService: _FakeLocationService(
        fixes: const [LocationFix(coordinate: _origin, accuracyMeters: 10)],
      ),
      osrmClient: _FakeOsrmClient(null),
    );
    await settleNavigation(tester);

    expect(find.textContaining('Rute gagal dihitung'), findsOneWidget);
    expect(find.text('Hitung ulang rute'), findsOneWidget);
  });

  testWidgets('tombol kembali menutup halaman', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => NavigationPage(
                      destination: _destination,
                      locationService: _FakeLocationService(),
                      osrmClient: _FakeOsrmClient(_route),
                      headingService: _FakeHeadingService(),
                    ),
                  ),
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Navigasi'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Buka'), findsOneWidget);
  });
}
