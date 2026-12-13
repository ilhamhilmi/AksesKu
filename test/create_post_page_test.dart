import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/core/location/location_service.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/create/create_post_page.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/route.dart';

import 'fakes/fake_place_repository.dart';

class _FakeLocationService extends Fake implements LocationService {
  _FakeLocationService({this.access = LocationAccess.granted});

  LocationAccess access;
  int requests = 0;
  int settingsOpened = 0;
  int reads = 0;
  double latitude = -6.2;
  double accuracy = 8;

  @override
  Future<LocationAccess> checkAccess({bool request = false}) async {
    if (request) {
      requests++;
      access = LocationAccess.granted;
    }
    return access;
  }

  @override
  Future<void> openAppSettings() async => settingsOpened++;

  @override
  Future<LocationFix> readCurrentPosition() async {
    reads++;
    return LocationFix(
      coordinate: Coordinate(latitude: latitude, longitude: 106.9),
      accuracyMeters: accuracy,
    );
  }
}

void main() {
  final photo = PostPhoto(
    bytes: Uint8List.fromList(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
        'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      ),
    ),
    extension: 'png',
  );

  Widget wrap(PlaceRepository repository, LocationService location) =>
      MaterialApp(
        theme: AppTheme.light,
        home: CreatePostPage(
          repository: repository,
          initialPhoto: photo,
          locationService: location,
        ),
      );

  Future<void> scrollTo(
    WidgetTester tester,
    String text, {
    double delta = 150,
  }) async {
    await tester.scrollUntilVisible(
      find.text(text),
      delta,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('form menampilkan isian dan lokasi otomatis', (tester) async {
    final location = _FakeLocationService();
    await tester.pumpWidget(wrap(FakePlaceRepository(), location));
    await tester.pumpAndSettle();

    expect(find.text('Detail Postingan'), findsOneWidget);
    expect(find.text('Bagikan dari tempat kamu berada'), findsOneWidget);
    expect(find.text('Lokasi siap'), findsOneWidget);
    expect(find.text('Gunakan lokasi saya'), findsNothing);
    expect(location.requests, 0);
    expect(find.text('Nama tempat'), findsOneWidget);
    expect(find.textContaining('Cerita'), findsOneWidget);
    await scrollTo(tester, 'Kategori Tempat');
    expect(find.text('Kategori Tempat'), findsOneWidget);

    await tester.tap(find.text('Kategori Tempat'));
    await tester.pumpAndSettle();
    expect(find.text('Pusat Perbelanjaan'), findsNothing);
    await tester.tap(find.text('Wisata'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    expect(find.text('Wisata'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Lokasi'), findsOneWidget);
    expect(find.text('Lokasi postingan'), findsOneWidget);
  });

  testWidgets('izin lokasi diminta setelah tombol ditekan', (tester) async {
    final location = _FakeLocationService(access: LocationAccess.requestable);
    await tester.pumpWidget(wrap(FakePlaceRepository(), location));
    await tester.pumpAndSettle();

    expect(location.requests, 0);
    expect(location.reads, 0);
    await tester.tap(find.text('Gunakan lokasi saya'));
    await tester.pumpAndSettle();

    expect(location.requests, 1);
    expect(location.reads, 1);
    expect(find.text('Lokasi siap'), findsOneWidget);
    expect(find.text('Bagikan dari tempat kamu berada'), findsOneWidget);
    expect(find.text('Gunakan lokasi saya'), findsNothing);
  });

  testWidgets('izin diblokir dan GPS kurang akurat bisa dipulihkan', (
    tester,
  ) async {
    final location = _FakeLocationService(access: LocationAccess.blocked);
    await tester.pumpWidget(wrap(FakePlaceRepository(), location));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka pengaturan'));
    expect(location.settingsOpened, 1);
    location.access = LocationAccess.granted;
    location.accuracy = 100;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.textContaining('belum cukup akurat'), findsOneWidget);
    await scrollTo(tester, 'Posting');
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Posting'))
          .onPressed,
      isNull,
    );
    await scrollTo(tester, 'Coba lagi', delta: -150);
    location.accuracy = 10;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    await scrollTo(tester, 'Lokasi siap', delta: -150);
    expect(find.text('Lokasi siap'), findsOneWidget);
    expect(location.requests, 0);
  });

  testWidgets('posting cek ulang lokasi dan memperbarui pin', (tester) async {
    final repository = FakePlaceRepository();
    final location = _FakeLocationService();
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => CreatePostPage(
                    repository: repository,
                    initialPhoto: photo,
                    locationService: location,
                  ),
                ),
              );
            },
            child: const Text('buka'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Taman Suropati');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Jalur masuk landai.',
    );

    await scrollTo(tester, 'Kategori Tempat');
    await tester.tap(find.text('Kategori Tempat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kuliner'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    await scrollTo(tester, 'Fasilitas Disabilitas');
    await tester.tap(find.text('Fasilitas Disabilitas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramp landai'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    await scrollTo(tester, 'Posting');
    location.latitude = -6.21;
    await tester.tap(find.text('Posting'));
    await tester.pumpAndSettle();
    expect(repository.lastPostLatitude, isNull);
    expect(find.textContaining('Cek pin terbaru'), findsOneWidget);
    expect(result, isNull);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    location.latitude = -6.2101;
    await tester.tap(find.text('Posting'));
    await tester.pumpAndSettle();

    expect(repository.lastPostName, 'Taman Suropati');
    expect(repository.lastPostCategory, PlaceCategory.kuliner);
    expect(repository.lastPostDescription, 'Jalur masuk landai.');
    expect(repository.lastPostPhotos, hasLength(1));
    expect(repository.lastPostLatitude, -6.2101);
    expect(result, isTrue);
  });

  testWidgets('back meminta konfirmasi sebelum meninggalkan form', (
    tester,
  ) async {
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => CreatePostPage(
                    repository: FakePlaceRepository(),
                    initialPhoto: photo,
                    locationService: _FakeLocationService(),
                  ),
                ),
              );
            },
            child: const Text('buka'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Tinggalkan postingan?'), findsOneWidget);

    await tester.tap(find.text('Lanjut mengisi'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Postingan'), findsOneWidget);
    expect(result, isNull);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Postingan'), findsNothing);
    expect(result, isFalse);
  });
}
