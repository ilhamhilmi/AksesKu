import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';
import 'package:hci_flutter/widgets/post_card.dart';

final post = Post(
  id: 'test',
  placeName: 'Taman Suropati',
  posterName: 'Dinda Prameswari',
  category: PlaceCategory.wisata,
  story: 'Jalur masuk landai dan ada guiding block di sepanjang trotoar.',
  coverImageUrl: 'https://example.com/foto.jpg',
  likeCount: 12,
  facilities: [Facility.ramp, Facility.lift, Facility.accessibleToilet],
  postedAt: DateTime(2026, 11, 2),
);

void main() {
  testWidgets('menampilkan isi kartu dan meneruskan aksi', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    var likes = 0;
    var details = 0;
    var navigations = 0;
    var menus = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: PostCard(
              post: post,
              isLiked: false,
              onLike: () => likes++,
              onDetail: () => details++,
              onNavigate: () => navigations++,
              onMenu: () => menus++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Taman Suropati'), findsOneWidget);
    expect(find.text('Dinda Prameswari'), findsOneWidget);
    expect(find.text('Wisata'), findsOneWidget);
    expect(find.text('Diposting 2 Nov 2026'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Ramp landai'), findsOneWidget);
    expect(find.text('Lift aksesibel'), findsOneWidget);
    expect(find.text('Toilet aksesibel'), findsOneWidget);
    expect(find.text('Lihat Detail'), findsOneWidget);
    expect(find.text('Navigasi'), findsOneWidget);
    final cover = tester.getSize(find.byType(AspectRatio));
    expect(cover.width, cover.height);

    await tester.tap(find.text('Lihat Detail'));
    await tester.tap(find.text('Navigasi'));
    await tester.tap(find.byIcon(Icons.thumb_up_alt_outlined));
    await tester.tap(find.byTooltip('Menu postingan'));

    expect(details, 1);
    expect(navigations, 1);
    expect(likes, 1);
    expect(menus, 1);
  });
}
