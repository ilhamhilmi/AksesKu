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

class _FakeLocationService implements LocationService {
  const _FakeLocationService();

  @override
  Future<void> ensurePermission() async {}

  @override
  Future<void> openAppSettings() async {}

  @override
  Stream<LocationFix> watchPosition() => Stream.value(
    const LocationFix(
      coordinate: Coordinate(latitude: -6.2, longitude: 106.9),
      accuracyMeters: 8,
    ),
  );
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

  Widget wrap(PlaceRepository repository) => MaterialApp(
    theme: AppTheme.light,
    home: CreatePostPage(
      repository: repository,
      initialPhoto: photo,
      locationService: const _FakeLocationService(),
    ),
  );

  testWidgets('form menampilkan isian dan lokasi otomatis', (tester) async {
    await tester.pumpWidget(wrap(FakePlaceRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Detail Postingan'), findsOneWidget);
    expect(find.text('Nama tempat'), findsOneWidget);
    expect(find.textContaining('Cerita'), findsOneWidget);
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
    expect(find.text('Lokasi kamu'), findsOneWidget);
  });

  testWidgets('kirim meneruskan isian ke repository lalu menutup halaman', (
    tester,
  ) async {
    final repository = FakePlaceRepository();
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
                    locationService: const _FakeLocationService(),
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

    await tester.tap(find.text('Kategori Tempat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kuliner'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fasilitas Disabilitas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramp landai'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Posting'));
    await tester.pumpAndSettle();

    expect(repository.lastPostName, 'Taman Suropati');
    expect(repository.lastPostCategory, PlaceCategory.kuliner);
    expect(repository.lastPostDescription, 'Jalur masuk landai.');
    expect(repository.lastPostPhotos, hasLength(1));
    expect(repository.lastPostLatitude, -6.2);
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
                    locationService: const _FakeLocationService(),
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
