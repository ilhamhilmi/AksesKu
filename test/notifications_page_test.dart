import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/design_system/app_theme.dart';
import 'package:hci_flutter/features/notifications/notifications_page.dart';
import 'package:hci_flutter/features/profile/user_posts_page.dart';
import 'package:hci_flutter/widgets/level_badge.dart';
import 'package:hci_flutter/widgets/living_blob.dart';

import 'fakes/fake_place_repository.dart';

MobileNotification _like({
  List<String> names = const ['A'],
  List<String> avatars = const ['', ''],
  int total = 6,
}) {
  return MobileNotification(
    id: 'notif-like',
    type: MobileNotificationType.like,
    coverUrl: 'https://example.com/foto.jpg',
    actorNames: names,
    actorAvatars: avatars,
    likeTotal: total,
  );
}

MobileNotification _badge({int level = 2}) {
  return MobileNotification(
    id: 'notif-badge',
    type: MobileNotificationType.badge,
    level: level,
  );
}

class _RetryNotificationsRepository extends FakePlaceRepository {
  _RetryNotificationsRepository(this.error);

  PlaceDataException? error;

  @override
  Future<List<MobileNotification>> fetchNotifications() async {
    final failure = error;
    error = null;
    if (failure != null) throw failure;
    return super.fetchNotifications();
  }
}

Future<void> _pumpNotifications(
  WidgetTester tester,
  List<MobileNotification> notifications, {
  FakePlaceRepository? repository,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: NotificationsPage(
        repository:
            repository ??
            FakePlaceRepository(
              posts: [samplePost],
              notifications: notifications,
            ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('like digabung jadi satu baris dengan jumlah lainnya', (
    tester,
  ) async {
    await _pumpNotifications(tester, [_like()]);

    expect(
      find.text('A dan 5 lainnya merasa terbantu oleh postingan kamu'),
      findsOneWidget,
    );
  });

  testWidgets('satu penyuka memakai namanya saja', (tester) async {
    await _pumpNotifications(tester, [_like(total: 1)]);

    expect(find.text('A merasa terbantu oleh postingan kamu'), findsOneWidget);
  });

  testWidgets('avatar menumpuk untuk dua penyuka terakhir', (tester) async {
    await _pumpNotifications(tester, [
      _like(names: ['A', 'B']),
    ]);

    expect(find.byKey(const ValueKey('notification-avatar-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('notification-avatar-1')), findsOneWidget);
  });

  testWidgets('upgrade badge tampil sebagai baris sendiri', (tester) async {
    await _pumpNotifications(tester, [_badge()]);

    expect(find.text('Kamu mendapat badge Rajin Membantu'), findsOneWidget);
    expect(find.byType(LevelBadge), findsOneWidget);
  });

  testWidgets('kotak masuk membedakan postingan tidak tayang dan diturunkan', (
    tester,
  ) async {
    await _pumpNotifications(tester, [
      mobileNotificationFromJson({
        'id': '1',
        'type': 'POST_REJECTED',
        'place_name': 'Taman A',
      }),
      mobileNotificationFromJson({
        'id': '2',
        'type': 'POST_REMOVED',
        'place_name': 'Taman B',
      }),
    ]);

    expect(find.textContaining('“Taman A” tidak tayang'), findsOneWidget);
    expect(find.textContaining('“Taman B” diturunkan'), findsOneWidget);
  });

  testWidgets('tap notifikasi like membuka halaman postingan pengguna', (
    tester,
  ) async {
    await _pumpNotifications(tester, [_like()]);

    await tester.tap(find.textContaining('merasa terbantu'));
    await tester.pumpAndSettle();

    expect(find.byType(UserPostsPage), findsOneWidget);
  });

  testWidgets('kotak masuk kosong menampilkan pesan', (tester) async {
    await _pumpNotifications(tester, []);

    expect(find.text('Belum ada notifikasi.'), findsOneWidget);
  });

  for (final (error, state) in [
    (const NotificationConnectionException(), LivingBlobState.offline),
    (
      const PlaceDataException('Gagal memuat notifikasi. Coba lagi.'),
      LivingBlobState.error,
    ),
  ]) {
    testWidgets('notifikasi membedakan ${state.name} dan bisa dicoba lagi', (
      tester,
    ) async {
      await _pumpNotifications(
        tester,
        [],
        repository: _RetryNotificationsRepository(error),
      );
      final blob = find.byType(LivingBlob);
      expect(tester.widget<LivingBlob>(blob).state, state);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(tester.widget<LivingBlob>(blob).state, LivingBlobState.empty);
    });
  }

  testWidgets('membuka halaman menandai semua notifikasi terbaca', (
    tester,
  ) async {
    final repository = FakePlaceRepository(
      posts: [samplePost],
      notifications: [_like()],
      unreadNotifications: 3,
    );
    await _pumpNotifications(tester, [], repository: repository);

    expect(repository.unreadNotifications, 0);
  });
}
