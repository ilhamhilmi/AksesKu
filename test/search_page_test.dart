import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/search/search_page.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/widgets/post_card.dart';

import 'fakes/fake_place_repository.dart';

Future<void> pumpSearchPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SearchPage(repository: FakePlaceRepository(posts: [samplePost])),
      ),
    ),
  );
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

  testWidgets('menekan kategori menampilkan hasil', (tester) async {
    await pumpSearchPage(tester);

    await tester.tap(find.text('Wisata'));
    await tester.pumpAndSettle();

    expect(find.text('Hasil Kategori Wisata'), findsOneWidget);
    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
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

    expect(find.text('Hasil Fasilitas Ramp landai'), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
  });

  testWidgets('submit lewat keyboard menampilkan hasil pencarian', (
    tester,
  ) async {
    await pumpSearchPage(tester);

    await tester.enterText(find.byType(TextField), 'taman');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.textContaining('Pencarian "taman"'), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
  });
}
