import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart' show FlutterMap, MarkerLayer;
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/core/location/location_service.dart';
import 'package:hci_flutter/design_system/app_colors.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/design_system/app_tokens.dart';
import 'package:hci_flutter/features/create/create_post_page.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/route.dart';
import 'package:hci_flutter/widgets/living_blob.dart';

import 'fakes/fake_place_repository.dart';

class _FakeLocationService extends Fake implements LocationService {
  _FakeLocationService({this.access = LocationAccess.granted});

  LocationAccess access;
  int requests = 0;
  int settingsOpened = 0;
  int reads = 0;
  double latitude = -6.2;
  double accuracy = 8;
  Completer<void>? pendingFix;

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
    await pendingFix?.future;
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

  Widget reduceMotion(BuildContext context, Widget? child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  );

  Widget wrap(
    PlaceRepository repository,
    LocationService location, {
    bool animate = false,
  }) => MaterialApp(
    theme: AppTheme.light,
    builder: animate ? null : reduceMotion,
    home: CreatePostPage(
      repository: repository,
      initialPhoto: photo,
      locationService: location,
    ),
  );

  final radarRings = find.descendant(
    of: find.byType(MarkerLayer),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    ),
  );

  Future<void> scrollTo(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> fillDetails(
    WidgetTester tester, {
    String category = 'Wisata',
  }) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'Taman Suropati');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Jalur masuk landai.',
    );
    await scrollTo(tester, 'Kategori Tempat');
    await tester.tap(find.text('Kategori Tempat'));
    await tester.pumpAndSettle();
    expect(find.text('Pusat Perbelanjaan'), findsNothing);
    await tester.tap(find.text(category));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
  }

  Future<void> openLocationStep(WidgetTester tester) async {
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
  }

  testWidgets('dua langkah menjaga isian dan menganimasikan progres', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final location = _FakeLocationService();
    await tester.pumpWidget(
      wrap(FakePlaceRepository(), location, animate: true),
    );
    await tester.pumpAndSettle();

    Color? segmentColor(int index) {
      final segment = find.descendant(
        of: find.byType(AnimatedContainer).at(index),
        matching: find.byType(DecoratedBox),
      );
      return (tester.widget<DecoratedBox>(segment).decoration as BoxDecoration)
          .color;
    }

    final colors = AppTheme.light.colorScheme;
    expect(find.text('Detail Postingan'), findsOneWidget);
    expect(find.text('Bagikan dari tempat kamu berada'), findsNothing);
    final detailsStep = find.text('1/2 — Ceritakan tempatnya');
    final firstSegment = find.byType(AnimatedContainer).first;
    expect(segmentColor(0), colors.primary);
    expect(segmentColor(1), colors.onSurfaceVariant);
    expect(tester.widget<Text>(detailsStep).style?.color, segmentColor(1));
    expect(
      tester.getBottomLeft(detailsStep).dy,
      lessThan(tester.getTopLeft(firstSegment).dy),
    );
    expect(
      tester.getBottomLeft(firstSegment).dy,
      lessThan(
        tester.getTopLeft(find.widgetWithText(FilledButton, 'Berikutnya')).dy,
      ),
    );

    await openLocationStep(tester);
    expect(find.text('Detail Postingan'), findsOneWidget);
    expect(location.reads, 0);

    await fillDetails(tester);
    await tester.tap(find.text('Berikutnya'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(segmentColor(0), isNot(anyOf(colors.primary, AppColors.success600)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(segmentColor(0), AppColors.success600);
    expect(segmentColor(1), colors.primary);
    expect(find.text('2/2 — Cek lokasi postingan'), findsOneWidget);
    expect(find.text('Lokasi'), findsOneWidget);
    expect(find.text('Bagikan dari tempat kamu berada'), findsOneWidget);
    expect(find.text('Lokasi postingan'), findsOneWidget);
    expect(find.text('Lokasi siap'), findsNothing);
    expect(find.text('Gunakan lokasi saya'), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
    expect(location.requests, 0);
    expect(location.reads, 1);
    final map = find.byType(FlutterMap);
    final viewport = tester.getRect(find.byType(CustomScrollView));
    final mapTop = tester.getTopLeft(map).dy;
    expect(
      tester.getSize(map).height,
      closeTo(viewport.bottom - mapTop - AppSpacing.lg, 0.01),
      reason: 'Map should fill the remaining body above the footer.',
    );
    expect(radarRings, findsNWidgets(2));
    final ringSize = tester.getSize(radarRings.first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(radarRings.first), isNot(ringSize));

    await tester.binding.setSurfaceSize(const Size(390, 700));
    await tester.pump();
    expect(tester.getSize(map).height, 220);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(segmentColor(0), isNot(anyOf(colors.primary, AppColors.success600)));
    await tester.pumpAndSettle();
    expect(segmentColor(0), colors.primary);
    expect(segmentColor(1), colors.onSurfaceVariant);
    expect(find.text('Taman Suropati'), findsOneWidget);
    expect(find.text('Jalur masuk landai.'), findsOneWidget);
    expect(find.text('Wisata'), findsOneWidget);
    expect(find.text('Tinggalkan postingan?'), findsNothing);
  });

  testWidgets('loader tampil di tengah sampai lokasi tersedia', (tester) async {
    final pendingFix = Completer<void>();
    final location = _FakeLocationService()..pendingFix = pendingFix;
    await tester.pumpWidget(
      wrap(FakePlaceRepository(), location, animate: true),
    );
    await fillDetails(tester);
    await tester.tap(find.text('Berikutnya'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final blob = find.byType(LivingBlob);
    expect(tester.widget<LivingBlob>(blob).state, LivingBlobState.loading);
    expect(find.text('Lagi mencari lokasimu…'), findsOneWidget);
    expect(find.text('Bagikan dari tempat kamu berada'), findsNothing);
    expect(find.byType(FlutterMap), findsNothing);
    final cta = find.widgetWithText(FilledButton, 'Posting');
    expect(tester.widget<FilledButton>(cta).onPressed, isNull);

    pendingFix.complete();
    await tester.pump();
    expect(find.text('Lagi mencari lokasimu…'), findsNothing);
    expect(find.text('Bagikan dari tempat kamu berada'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(tester.widget<FilledButton>(cta).onPressed, isNotNull);
  });

  testWidgets('izin lokasi diminta setelah tombol ditekan', (tester) async {
    final location = _FakeLocationService(access: LocationAccess.requestable);
    await tester.pumpWidget(wrap(FakePlaceRepository(), location));
    await tester.pumpAndSettle();
    await fillDetails(tester);
    await openLocationStep(tester);

    expect(location.requests, 0);
    expect(location.reads, 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Gunakan lokasi saya'));
    await tester.pumpAndSettle();

    expect(location.requests, 1);
    expect(location.reads, 1);
    expect(find.text('Lokasi postingan'), findsOneWidget);
    expect(find.text('Lokasi siap'), findsNothing);
    expect(find.text('Bagikan dari tempat kamu berada'), findsOneWidget);
    expect(find.text('Gunakan lokasi saya'), findsNothing);
    expect(radarRings, findsOneWidget);
  });

  testWidgets('izin diblokir dan GPS kurang akurat bisa dipulihkan', (
    tester,
  ) async {
    final location = _FakeLocationService(access: LocationAccess.blocked);
    await tester.pumpWidget(wrap(FakePlaceRepository(), location));
    await tester.pumpAndSettle();
    await fillDetails(tester);
    await openLocationStep(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Buka pengaturan'));
    expect(location.settingsOpened, 1);
    location.access = LocationAccess.granted;
    location.accuracy = 100;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.textContaining('belum cukup akurat'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Posting'))
          .onPressed,
      isNull,
    );
    location.accuracy = 10;
    await tester.tap(find.widgetWithText(FilledButton, 'Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Lokasi postingan'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    expect(location.requests, 0);
  });

  testWidgets('posting cek ulang lokasi dan memperbarui pin', (tester) async {
    final repository = FakePlaceRepository();
    final location = _FakeLocationService();
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: reduceMotion,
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

    await fillDetails(tester, category: 'Kuliner');

    await scrollTo(tester, 'Fasilitas Disabilitas');
    await tester.tap(find.text('Fasilitas Disabilitas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramp landai'));
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    await openLocationStep(tester);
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
