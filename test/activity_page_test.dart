import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hci_flutter/core/config/app_preferences.dart';
import 'package:hci_flutter/features/detail/place_detail_page.dart';
import 'package:hci_flutter/features/menu/menu_page.dart';

import 'fakes/fake_place_repository.dart';

void main() {
  testWidgets(
    'aktivitas menampilkan grid dan sinkron dengan hapus komentar di detail',
    (tester) async {
      final repository = FakePlaceRepository(
        posts: [samplePost],
        likedIds: {samplePost.id},
      );
      await repository.sendComment(samplePost.id, 'Komentar dari aktivitas');
      await repository.sendComment(samplePost.id, 'Komentar dari detail');
      final user = repository.authUser;
      repository.authUser = repository.otherUser;
      await repository.sendComment(samplePost.id, 'Komentar pengguna lain');
      repository.authUser = user;

      await tester.pumpWidget(
        AppPreferencesScope(
          preferences: AppPreferences(),
          child: MaterialApp(home: MenuPage(repository: repository)),
        ),
      );
      await tester.tap(find.text('Aktivitas'));
      await tester.pumpAndSettle();

      final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      final layout =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(layout.crossAxisCount, 3);
      expect(grid.delegate.estimatedChildCount, 1);

      await tester.tap(find.text('Komentar'));
      await tester.pumpAndSettle();
      expect(find.text('Komentar pengguna lain'), findsNothing);
      await tester.tap(find.byTooltip('Hapus komentar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Komentar dari aktivitas'), findsOneWidget);
      expect(find.text('Komentar dari detail'), findsOneWidget);

      final activityCard = find.widgetWithText(Card, 'Komentar dari aktivitas');
      await tester.tap(
        find.descendant(
          of: activityCard,
          matching: find.byTooltip('Hapus komentar'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Komentar dari aktivitas'), findsNothing);

      await tester.tap(find.text('Komentar dari detail'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceDetailPage), findsOneWidget);
      final detailScroll = find
          .descendant(
            of: find.byType(PlaceDetailPage),
            matching: find.byType(Scrollable),
          )
          .first;
      final unlike = find.byTooltip('Batalkan suka');
      await tester.scrollUntilVisible(unlike, 160, scrollable: detailScroll);
      await tester.pumpAndSettle();
      await tester.tap(unlike);
      await tester.pumpAndSettle();
      final ownComment = find.text('Komentar dari detail');
      await tester.scrollUntilVisible(
        ownComment,
        160,
        scrollable: detailScroll,
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hapus komentar'), findsOneWidget);
      await tester.longPress(ownComment);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(ownComment, findsNothing);
      expect(find.text('Komentar pengguna lain'), findsOneWidget);

      Navigator.of(tester.element(find.byType(PlaceDetailPage))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Belum ada komentar.'), findsOneWidget);
      await tester.tap(find.text('Disukai'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada postingan yang disukai.'), findsOneWidget);
    },
  );
}
