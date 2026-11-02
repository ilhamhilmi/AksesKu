import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/search/search_page.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';

Future<void> pumpSearchPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(body: SearchPage()),
    ),
  );
}

FilledButton searchButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const ValueKey('search-submit')));

void main() {
  testWidgets(
    'menampilkan search bar, kategori tempat, dan kategori fasilitas',
    (tester) async {
      await pumpSearchPage(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byKey(const ValueKey('search-submit')), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);

      expect(find.text('Kategori tempat'), findsOneWidget);
      for (final category in PlaceCategory.values) {
        expect(find.text(category.label), findsOneWidget);
      }

      await tester.scrollUntilVisible(
        find.text('Parkir aksesibel'),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Kategori fasilitas'), findsOneWidget);
      for (final facility in Facility.values) {
        expect(find.text(facility.label), findsOneWidget);
      }
    },
  );

  testWidgets('tombol Cari aktif setelah ada kata kunci', (tester) async {
    await pumpSearchPage(tester);

    expect(searchButton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'taman');
    await tester.pump();

    expect(searchButton(tester).onPressed, isNotNull);
  });

  testWidgets('menekan kategori menampilkan placeholder halaman', (
    tester,
  ) async {
    await pumpSearchPage(tester);

    await tester.tap(find.text('Wisata'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('Membuka kategori Wisata'), findsOneWidget);
  });

  testWidgets('menekan kategori fasilitas menampilkan placeholder halaman', (
    tester,
  ) async {
    await pumpSearchPage(tester);

    await tester.scrollUntilVisible(
      find.text('Ramp landai'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ramp landai'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.textContaining('Membuka tempat dengan fasilitas Ramp landai'),
      findsOneWidget,
    );
  });

  testWidgets('tombol Cari menampilkan ringkasan pencarian', (tester) async {
    await pumpSearchPage(tester);

    await tester.enterText(find.byType(TextField), 'taman');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('search-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('Mencari "taman"'), findsOneWidget);
  });
}
