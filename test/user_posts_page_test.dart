import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/profile/profile_page.dart';
import 'package:hci_flutter/features/profile/user_posts_page.dart';
import 'package:hci_flutter/widgets/post_thumbnail.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';

import 'fakes/fake_place_repository.dart';

Post _post(String id, String name, String posterId) => Post(
  id: id,
  placeName: name,
  posterName: 'Dinda Prameswari',
  posterId: posterId,
  category: PlaceCategory.wisata,
  story: 'Jalur masuk landai.',
  coverImageUrl: 'https://example.com/$id.jpg',
  likeCount: 3,
  facilities: const [],
  postedAt: DateTime(2026, 11, 1),
);

void main() {
  testWidgets('grid membuka postingan yang dipilih dan bisa digulir dua arah', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = FakePlaceRepository(
      posts: [
        _post('a', 'Tempat terbaru', 'user-1'),
        _post('b', 'Tempat yang dipilih', 'user-1'),
        _post('c', 'Tempat terlama', 'user-1'),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: ProfilePage(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PostThumbnail).at(1));
    await tester.pumpAndSettle();

    final scroll = find.byType(CustomScrollView);
    final top = tester.getTopLeft(scroll).dy;
    expect(
      tester.getTopLeft(find.text('Tempat yang dipilih')).dy,
      greaterThan(top),
    );
    expect(
      tester.getTopLeft(find.text('Tempat yang dipilih')).dy,
      lessThan(top + 500),
    );

    await tester.drag(scroll, const Offset(0, 650));
    await tester.pumpAndSettle();
    final newer = find.text('Tempat terbaru').hitTestable();
    expect(newer, findsOneWidget);

    await tester.drag(scroll, const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.drag(scroll, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Tempat terlama').hitTestable(), findsOneWidget);
  });

  testWidgets('tekan pemosting membuka profil pemilik postingan', (
    tester,
  ) async {
    final repository = FakePlaceRepository(
      posts: [_post('b', 'Stasiun', 'user-2')],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: UserPostsPage(
          repository: repository,
          userId: 'user-2',
          title: 'Postingan',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dinda Prameswari'));
    await tester.pumpAndSettle();
    expect(find.text('@rani'), findsOneWidget);
    expect(find.text('Edit profil'), findsNothing);
  });

  testWidgets('menampilkan semua postingan milik pengguna itu saja', (
    tester,
  ) async {
    final repository = FakePlaceRepository(
      posts: [
        _post('a', 'Taman Suropati', 'user-1'),
        _post('b', 'Kopi Braga', 'user-1'),
        _post('c', 'Stasiun Bandung', 'user-2'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: UserPostsPage(
          repository: repository,
          userId: 'user-1',
          title: 'Dinda Prameswari',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Dinda Prameswari'),
      ),
      findsOneWidget,
    );
    expect(find.text('Taman Suropati'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Kopi Braga'), findsOneWidget);
    expect(find.text('Stasiun Bandung'), findsNothing);
  });
}
