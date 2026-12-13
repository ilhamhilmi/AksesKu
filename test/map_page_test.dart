import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/location/location_service.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/map/map_page.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';
import 'package:hci_flutter/widgets/post_card.dart';

import 'fakes/fake_place_repository.dart';

class _FakeLocationService extends Fake implements LocationService {
  @override
  Future<void> ensurePermission() async {}

  @override
  Stream<LocationFix> watchPosition() => Stream<LocationFix>.empty();

  @override
  Future<void> openAppSettings() async {}
}

Post _post({
  required String id,
  required String name,
  double? latitude = -6.2,
  double? longitude = 106.816666,
}) {
  return Post(
    id: id,
    placeName: name,
    posterName: 'Dinda Prameswari',
    posterId: 'user-1',
    category: PlaceCategory.wisata,
    story: 'Jalur masuk landai.',
    coverImageUrl: 'https://example.com/$id.jpg',
    likeCount: 0,
    facilities: const [],
    postedAt: DateTime(2026, 11, 1),
    latitude: latitude,
    longitude: longitude,
  );
}

bool _isPin(Widget widget) {
  final key = widget.key;
  return key is ValueKey<String> && key.value.startsWith('map-pin-');
}

Future<void> _pumpMap(
  WidgetTester tester,
  List<Post> posts, {
  bool dark = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: Scaffold(
        body: MapPage(
          repository: FakePlaceRepository(posts: posts),
          locationService: _FakeLocationService(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('tema gelap mengubah gambar peta tanpa menyaring pin', (
    tester,
  ) async {
    final posts = [_post(id: 'a', name: 'Taman Suropati')];
    await _pumpMap(tester, posts);
    expect(find.byType(ColorFiltered), findsNothing);

    await _pumpMap(tester, posts, dark: true);
    final filter = find.byType(ColorFiltered);
    expect(filter, findsWidgets);
    expect(
      find.descendant(of: filter, matching: find.byWidgetPredicate(_isPin)),
      findsNothing,
    );
  });

  testWidgets('postingan di koordinat sama jadi satu pin dengan badge', (
    tester,
  ) async {
    await _pumpMap(tester, [
      _post(id: 'a', name: 'Taman Suropati'),
      _post(id: 'b', name: 'Kopi Braga'),
      _post(id: 'c', name: 'Tanpa Koordinat', latitude: null, longitude: null),
    ]);

    expect(find.byWidgetPredicate(_isPin), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('postingan tanpa koordinat tidak jadi pin', (tester) async {
    await _pumpMap(tester, [
      _post(id: 'a', name: 'Tanpa Koordinat', latitude: null, longitude: null),
    ]);

    expect(find.byWidgetPredicate(_isPin), findsNothing);
  });

  testWidgets('tap pin membuka kartu dan tombol X menutupnya', (tester) async {
    await _pumpMap(tester, [_post(id: 'a', name: 'Taman Suropati')]);

    await tester.tap(find.byWidgetPredicate(_isPin));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(PostCard), findsOneWidget);
    expect(find.text('Taman Suropati'), findsOneWidget);
    expect(find.byKey(const ValueKey('map-popup-close')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('map-popup-close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(PostCard), findsNothing);
  });
}
