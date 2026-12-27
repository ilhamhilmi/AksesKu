import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/config/app_preferences.dart';
import 'package:hci_flutter/core/config/browse_location.dart';
import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/core/location/location_service.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/search/search_page.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';
import 'package:hci_flutter/widgets/living_blob.dart';
import 'package:hci_flutter/widgets/living_blob_hero.dart';
import 'package:hci_flutter/widgets/post_card.dart';

import 'fakes/fake_location_service.dart';
import 'fakes/fake_place_repository.dart';

Future<FakePlaceRepository> pumpSearchPage(
  WidgetTester tester, {
  AppPreferences? preferences,
  LocationService? locationService,
  List<Post>? posts,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final repository = FakePlaceRepository(posts: posts ?? [samplePost]);
  final app = MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: SearchPage(
        repository: repository,
        locationService: locationService,
      ),
    ),
  );
  await tester.pumpWidget(
    preferences == null
        ? app
        : AppPreferencesScope(preferences: preferences, child: app),
  );
  return repository;
}

/// Mengetik seperti pengguna, lalu menunggu jeda debounce.
Future<void> typeQuery(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pilihan pencarian dan filter muncul hanya saat ada teks', (
    tester,
  ) async {
    await pumpSearchPage(tester);
    final toggle = find.byType(SegmentedButton<bool>);
    final filters = ['Kategori', 'Fasilitas', 'Urutkan'].map(find.byTooltip);
    for (final control in [toggle, ...filters]) {
      expect(control, findsNothing);
    }

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    for (final control in [toggle, ...filters]) {
      expect(control, findsNothing);
    }
    await typeQuery(tester, ' ');
    for (final control in [toggle, ...filters]) {
      expect(control, findsNothing);
    }

    await tester.enterText(find.byType(TextField), 'r');
    await tester.pump();
    for (final control in [toggle, ...filters]) {
      expect(control, findsOneWidget);
    }
    await tester.tap(find.text('Pengguna'));
    await typeQuery(tester, '');
    for (final control in [toggle, ...filters]) {
      expect(control, findsNothing);
    }
  });

  testWidgets('mode pengguna menyembunyikan filter dan membuka profil publik', (
    tester,
  ) async {
    await pumpSearchPage(tester);
    expect(find.byTooltip('Urutkan'), findsNothing);
    await typeQuery(tester, '@rani');
    await tester.tap(find.text('Pengguna'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kategori'), findsNothing);
    expect(find.byTooltip('Fasilitas'), findsNothing);
    expect(find.byTooltip('Urutkan'), findsNothing);
    await tester.tap(find.widgetWithText(ListTile, '@rani'));
    await tester.pumpAndSettle();
    expect(find.text('Rani Putri'), findsOneWidget);
    expect(find.text('Edit profil'), findsNothing);
    expect(find.byTooltip('Menu'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await typeQuery(tester, 'Putri');
    expect(find.text('@rani'), findsOneWidget);
    await tester.tap(find.text('Tempat'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Urutkan'), findsOneWidget);
    expect(find.text('@rani'), findsNothing);
  });

  testWidgets(
    'menampilkan search bar, kategori tempat, dan kategori fasilitas',
    (tester) async {
      await pumpSearchPage(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);

      expect(find.text('Jelajahi kategori'), findsOneWidget);
      for (final category in PlaceCategory.values) {
        expect(find.text(category.label), findsOneWidget);
      }

      await tester.scrollUntilVisible(
        find.text('Parkir aksesibel'),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      for (final facility in Facility.values) {
        expect(find.text(facility.label), findsOneWidget);
      }
    },
  );

  testWidgets('search bar tidak punya tombol terpisah', (tester) async {
    await pumpSearchPage(tester);

    expect(find.byType(FilledButton), findsNothing);
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets(
    'fokus ke search bar menyembunyikan header dan memunculkan back',
    (tester) async {
      await pumpSearchPage(tester);

      expect(find.text('Jelajahi'), findsOneWidget);
      final hero = find.byType(LivingBlobHero);
      expect(tester.widget<LivingBlobHero>(hero).amber, isTrue);
      expect(
        find.descendant(of: hero, matching: find.text('INFO AKSESIBILITAS')),
        findsOneWidget,
      );
      final blob = find.descendant(of: hero, matching: find.byType(LivingBlob));
      expect(
        tester.widget<LivingBlob>(blob).state,
        LivingBlobState.exploration,
      );
      expect(
        tester.getRect(hero).bottom,
        lessThan(tester.getRect(find.byType(TextField)).top),
      );

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      expect(find.text('Jelajahi'), findsNothing);
      expect(hero, findsNothing);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Jelajahi'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    },
  );

  testWidgets('hasil muncul saat mengetik tanpa submit', (tester) async {
    await pumpSearchPage(tester);

    await typeQuery(tester, 'taman');

    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
  });

  testWidgets('menekan kategori menampilkan hasil tanpa dropdown', (
    tester,
  ) async {
    final repository = await pumpSearchPage(tester);

    await tester.tap(find.text('Wisata'));
    await tester.pumpAndSettle();

    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
    expect(repository.lastCategories, {PlaceCategory.wisata});
    expect(find.byTooltip('Kategori'), findsNothing);
  });

  testWidgets('menekan kategori fasilitas menampilkan hasil', (tester) async {
    await pumpSearchPage(tester);

    await tester.scrollUntilVisible(
      find.text('Ramp landai'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Ramp landai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramp landai'));
    await tester.pumpAndSettle();

    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Ramp landai'), findsOneWidget);
  });

  testWidgets('memilih urutan mengirim sort ke repository', (tester) async {
    final repository = await pumpSearchPage(tester);

    await typeQuery(tester, 'taman');
    await tester.ensureVisible(find.byTooltip('Urutkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Urutkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paling membantu'));
    await tester.pumpAndSettle();

    expect(repository.lastSort, PostSort.mostHelpful);
  });

  testWidgets('kategori bisa dipilih lebih dari satu', (tester) async {
    final repository = await pumpSearchPage(tester);

    await tester.tap(find.text('Wisata'));
    await tester.pumpAndSettle();
    await typeQuery(tester, 'taman');

    await tester.tap(find.byTooltip('Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kuliner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(repository.lastCategories, {
      PlaceCategory.wisata,
      PlaceCategory.kuliner,
    });
    expect(find.text('2 kategori'), findsOneWidget);
  });

  testWidgets('fasilitas bisa dipilih lebih dari satu', (tester) async {
    final repository = await pumpSearchPage(tester);

    await tester.scrollUntilVisible(
      find.text('Ramp landai'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Ramp landai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramp landai'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(TextField),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await typeQuery(tester, 'taman');

    await tester.tap(find.byTooltip('Fasilitas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lift aksesibel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(repository.lastFacilities, {Facility.ramp, Facility.lift});
    expect(find.text('2 fasilitas'), findsOneWidget);
  });

  testWidgets('Semua Kategori mengembalikan filter ke default', (tester) async {
    final repository = await pumpSearchPage(tester);

    await tester.tap(find.text('Wisata'));
    await tester.pumpAndSettle();
    await typeQuery(tester, 'taman');

    await tester.tap(find.byTooltip('Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(repository.lastCategories, isEmpty);
    expect(find.byType(PostCard), findsOneWidget);
  });

  testWidgets('pencarian mode sekitar memakai lokasi dan radius', (
    tester,
  ) async {
    final preferences = AppPreferences();
    addTearDown(preferences.dispose);
    await preferences.setBrowseLocation(const BrowseLocation.nearby(10));
    final repository = await pumpSearchPage(
      tester,
      preferences: preferences,
      locationService: FakeLocationService(),
    );

    await typeQuery(tester, 'taman');

    expect(repository.lastLatitude, -6.2);
    expect(repository.lastLongitude, 106.9);
    expect(repository.lastRadiusKm, 10);
    expect(find.byType(PostCard), findsOneWidget);
  });

  testWidgets(
    'mode sekitar tanpa izin menampilkan empty state dan memuat ulang '
    'setelah preferensi berubah',
    (tester) async {
      final preferences = AppPreferences();
      addTearDown(preferences.dispose);
      await preferences.setBrowseLocation(const BrowseLocation.nearby(25));
      final repository = await pumpSearchPage(
        tester,
        preferences: preferences,
        locationService: FakeLocationService(
          access: LocationAccess.requestable,
        ),
      );

      await typeQuery(tester, 'taman');

      expect(repository.fetchCalls, 0);
      expect(find.byType(PostCard), findsNothing);
      expect(
        find.text(
          'Lokasi kamu belum bisa diakses. Izinkan akses lokasi atau pilih '
          'area lain untuk melihat postingan.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('browse-location-cta')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('browse-location-cta')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua lokasi'));
      await tester.pumpAndSettle();

      expect(repository.fetchCalls, 1);
      expect(repository.lastLatitude, isNull);
      expect(repository.lastRadiusKm, isNull);
      expect(find.byType(PostCard), findsOneWidget);
    },
  );

  testWidgets('pencarian area kosong menampilkan pesan area dan CTA', (
    tester,
  ) async {
    final preferences = AppPreferences();
    addTearDown(preferences.dispose);
    await preferences.setBrowseLocation(
      const BrowseLocation.area(code: '51.71', name: 'Kota Denpasar'),
    );
    final repository = await pumpSearchPage(
      tester,
      preferences: preferences,
      posts: const [],
    );

    await typeQuery(tester, 'taman');

    expect(repository.lastAreaCode, '51.71');
    expect(find.byType(PostCard), findsNothing);
    expect(find.text('Belum ada postingan di Kota Denpasar.'), findsOneWidget);
    expect(find.byKey(const ValueKey('browse-location-cta')), findsOneWidget);
  });
}
