import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/search/search_page.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/widgets/post_card.dart';

import 'fakes/fake_place_repository.dart';

Future<FakePlaceRepository> pumpSearchPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final repository = FakePlaceRepository(posts: [samplePost]);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: SearchPage(repository: repository)),
    ),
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
  testWidgets(
    'menampilkan search bar, kategori tempat, dan kategori fasilitas',
    (tester) async {
      await pumpSearchPage(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);

      expect(find.text('Kategori'), findsOneWidget);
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

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      expect(find.text('Jelajahi'), findsNothing);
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

  testWidgets('menekan kategori menampilkan hasil dan chip filter aktif', (
    tester,
  ) async {
    await pumpSearchPage(tester);

    await tester.tap(find.text('Wisata'));
    await tester.pumpAndSettle();

    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
    // Chip kategori menampilkan nilai terpilih bersama badge di kartu.
    expect(find.text('Wisata'), findsWidgets);
  });

  testWidgets('menekan kategori fasilitas menampilkan hasil', (tester) async {
    await pumpSearchPage(tester);

    await tester.scrollUntilVisible(
      find.text('Ramp landai'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ramp landai'));
    await tester.pumpAndSettle();

    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Ramp landai'), findsWidgets);
  });

  testWidgets('memilih urutan mengirim sort ke repository', (tester) async {
    final repository = await pumpSearchPage(tester);

    await typeQuery(tester, 'taman');
    await tester.ensureVisible(find.byTooltip('Urutkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Urutkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paling Membantu'));
    await tester.pumpAndSettle();

    expect(repository.lastSort, PostSort.mostHelpful);
  });

  testWidgets('kategori bisa dipilih lebih dari satu', (tester) async {
    final repository = await pumpSearchPage(tester);

    await tester.tap(find.text('Wisata'));
    await tester.pumpAndSettle();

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
    await tester.tap(find.text('Ramp landai'));
    await tester.pumpAndSettle();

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

    await tester.tap(find.byTooltip('Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(repository.lastCategories, isEmpty);
    expect(find.text('Jelajahi'), findsOneWidget);
  });
}
