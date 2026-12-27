import 'dart:async';
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/facility.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';

/// Urutan hasil pencarian.
enum PostSort { newest, oldest, mostHelpful }

class PlaceComment {
  const PlaceComment({
    required this.id,
    required this.authorId,
    required this.author,
    required this.text,
    required this.createdAt,
    this.avatarUrl,
    this.authorLikeTotal = 0,
  });

  final String id;
  final String authorId;
  final String author;
  final String text;
  final DateTime createdAt;
  final String? avatarUrl;
  final int authorLikeTotal;

  factory PlaceComment.fromJson(
    Map<String, dynamic> json, {
    int authorLikeTotal = 0,
  }) {
    final profile = json['profiles'] as Map?;
    final name = profile?['name'] as String?;
    return PlaceComment(
      id: json['id'] as String,
      authorId: json['author_id'] as String,
      author: name == null || name.trim().isEmpty ? 'Pengguna' : name,
      text: json['body'] as String,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      avatarUrl: profile?['avatar_url'] as String?,
      authorLikeTotal: authorLikeTotal,
    );
  }
}

typedef CommentActivity = ({Post post, PlaceComment comment, bool liked});

/// User Supabase Auth yang sedang masuk.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.username,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String username;
  final String? avatarUrl;
}

class LikeResult {
  const LikeResult({required this.liked, required this.likeCount});

  final bool liked;
  final int likeCount;
}

/// Foto yang akan diunggah bersama postingan baru.
class PostPhoto {
  const PostPhoto({required this.bytes, required this.extension});

  final Uint8List bytes;

  /// Tanpa titik: `jpg`, `png`, atau `webp`.
  final String extension;
}

class UserPostThumb {
  const UserPostThumb({
    required this.id,
    required this.coverUrl,
    required this.likeCount,
  });

  final String id;
  final String coverUrl;
  final int likeCount;
}

class UserProfileData {
  const UserProfileData({
    required this.name,
    this.username = '',
    this.avatarUrl,
    this.posts = const [],
    this.totalLikes = 0,
  });

  final String name;
  final String? avatarUrl;
  final List<UserPostThumb> posts;
  final String username;

  /// Akumulasi like seluruh postingan, dari RPC (tidak dibatasi 100 thumb).
  final int totalLikes;

  int get postCount => posts.length;
}

enum MobileNotificationType { like, badge, postRejected, postRemoved }

/// Satu baris kotak masuk: like yang digabung per postingan, atau upgrade badge.
class MobileNotification {
  const MobileNotification({
    required this.id,
    required this.type,
    this.placeName = '',
    this.coverUrl = '',
    this.actorNames = const [],
    this.actorAvatars = const [],
    this.likeTotal = 0,
    this.level = 0,
  });

  final String id;
  final MobileNotificationType type;
  final String placeName;
  final String coverUrl;

  /// Penyuka terbaru lebih dulu, maksimal 2.
  final List<String> actorNames;
  final List<String> actorAvatars;
  final int likeTotal;

  /// 1 = 25 like, 2 = 50 like, 3 = 100 like.
  final int level;
}

class AuthRequiredException implements Exception {
  const AuthRequiredException();
}

/// Akses baca tempat dari Supabase.
abstract interface class PlaceRepository {
  AuthUser? get currentUser;

  Future<List<Post>> fetchFeed({
    Set<PlaceCategory> categories,
    Set<Facility> facilities,
    String? query,
    PostSort sort,
    int limit,
    int offset,
    String? userId,
    double? latitude,
    double? longitude,
    double? radiusKm,
    String? areaCode,
  });

  Future<List<String>> fetchPhotoUrls(String placeId);

  Future<List<PlaceComment>> fetchComments(String placeId);
  Future<PlaceComment> sendComment(String placeId, String text);
  Future<void> deleteComment(String commentId);
  Future<List<Post>> fetchLikedPosts({required int limit, required int offset});
  Future<List<CommentActivity>> fetchCommentActivity({
    required int limit,
    required int offset,
  });

  Future<UserProfileData> fetchUserProfile(String userId);

  Future<List<AuthUser>> searchProfiles(String query);
  Future<void> updateMyProfile({
    required String name,
    required String username,
    Uint8List? avatar,
  });

  Future<LikeResult> toggleLike(String placeId);

  Future<Set<String>> fetchLikedPlaceIds(Iterable<String> placeIds);

  /// Unggah foto dan kirim postingan untuk moderasi sebelum tayang.
  Future<void> createPost({
    required String name,
    required PlaceCategory category,
    required String description,
    required Set<Facility> facilities,
    required double latitude,
    required double longitude,
    required List<PostPhoto> photos,
  });

  Future<void> reportPost(
    String placeId, {
    required List<String> reasons,
    required String note,
  });

  /// Hapus postingan milik pengguna yang sedang masuk beserta fotonya.
  Future<void> deletePost(String placeId);

  /// Total like per pembuat postingan. Gagal = map kosong (badge tidak tampil).
  Future<Map<String, int>> fetchLikeTotals(Iterable<String> userIds);

  /// Kotak masuk pengguna yang sedang masuk, terbaru lebih dulu.
  Future<List<MobileNotification>> fetchNotifications();

  /// Jumlah notifikasi belum dibaca untuk badge lonceng.
  Future<int> fetchUnreadNotificationCount();

  /// Tandai semua notifikasi pengguna sudah dibaca.
  Future<void> markNotificationsRead();

  /// Perubahan notifikasi pengguna dari Supabase Realtime.
  Stream<void> watchNotifications();

  Future<void> signOut();
}

class PlaceDataException implements Exception {
  const PlaceDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NotificationConnectionException extends PlaceDataException {
  const NotificationConnectionException()
    : super('Gagal memuat notifikasi. Periksa koneksi lalu coba lagi.');
}

class SupabasePlaceRepository implements PlaceRepository {
  static const _commentFields =
      'id, author_id, body, created_at, profiles(name, avatar_url)';
  SupabasePlaceRepository(this._client);

  final SupabaseClient _client;
  AuthUser? _ownProfile;

  @override
  Future<List<Post>> fetchLikedPosts({
    required int limit,
    required int offset,
  }) async {
    if (_client.auth.currentUser == null) throw const AuthRequiredException();
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'my_liked_posts',
        params: {'p_limit': limit, 'p_offset': offset},
      );
      return await _withPosterLikes(
        rows.cast<Map<String, dynamic>>().map(postFromFeedJson).toList(),
      );
    } catch (_) {
      throw const PlaceDataException('Postingan yang disukai gagal dimuat.');
    }
  }

  @override
  Future<List<CommentActivity>> fetchCommentActivity({
    required int limit,
    required int offset,
  }) async {
    if (_client.auth.currentUser == null) throw const AuthRequiredException();
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'my_comment_activity',
        params: {'p_limit': limit, 'p_offset': offset},
      );
      final activity = rows.cast<Map<String, dynamic>>();
      final posts = await _withPosterLikes([
        for (final row in activity)
          postFromFeedJson(row['post'] as Map<String, dynamic>),
      ]);
      return [
        for (var index = 0; index < activity.length; index++)
          (
            post: posts[index],
            comment: PlaceComment.fromJson(activity[index]),
            liked: activity[index]['liked'] == true,
          ),
      ];
    } catch (_) {
      throw const PlaceDataException('Aktivitas komentar gagal dimuat.');
    }
  }

  @override
  Future<void> deleteComment(String commentId) async {
    if (_client.auth.currentUser == null) throw const AuthRequiredException();
    try {
      await _client.rpc<void>(
        'delete_place_comment',
        params: {'p_comment_id': commentId},
      );
    } catch (_) {
      throw const PlaceDataException('Komentar gagal dihapus. Coba lagi.');
    }
  }

  @override
  Future<List<PlaceComment>> fetchComments(String placeId) async {
    try {
      // shortcut: 100 komentar terbaru; tambahkan pagination bila perlu riwayat lebih panjang.
      final rows = await _client
          .from('place_comments')
          .select(_commentFields)
          .eq('place_id', placeId)
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .limit(100);
      final totals = await fetchLikeTotals({
        for (final row in rows) row['author_id'] as String,
      });
      return [
        for (final row in rows.reversed)
          PlaceComment.fromJson(
            row,
            authorLikeTotal: totals[row['author_id']] ?? 0,
          ),
      ];
    } catch (_) {
      throw const PlaceDataException('Komentar gagal dimuat.');
    }
  }

  @override
  Future<PlaceComment> sendComment(String placeId, String text) async {
    if (_client.auth.currentUser == null) throw const AuthRequiredException();
    try {
      final row = await _client
          .from('place_comments')
          .insert({'place_id': placeId, 'body': text.trim()})
          .select(_commentFields)
          .single();
      final authorId = row['author_id'] as String;
      final totals = await fetchLikeTotals([authorId]);
      return PlaceComment.fromJson(row, authorLikeTotal: totals[authorId] ?? 0);
    } catch (_) {
      throw const PlaceDataException('Komentar gagal dikirim. Coba lagi.');
    }
  }

  @override
  AuthUser? get currentUser {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    if (_ownProfile?.id == user.id) return _ownProfile;

    final metadata = user.userMetadata ?? const {};
    final email = user.email ?? '';
    final emailName = email.split('@').first;
    final name = (metadata['name'] as String?)?.trim();
    final username = (metadata['username'] as String?)?.trim();
    final avatarUrl = (metadata['avatar_url'] as String?)?.trim();

    final fallbackName = emailName.isEmpty ? 'Pengguna AksesKu' : emailName;

    return AuthUser(
      id: user.id,
      name: name == null || name.isEmpty ? fallbackName : name,
      username: username == null || username.isEmpty ? fallbackName : username,
      avatarUrl: avatarUrl == null || avatarUrl.isEmpty ? null : avatarUrl,
    );
  }

  @override
  Future<UserProfileData> fetchUserProfile(String userId) async {
    try {
      final profile = await _client
          .from('profile_directory')
          .select('name, username, avatar_url')
          .eq('id', userId)
          .single();
      if (_client.auth.currentUser?.id == userId) {
        _ownProfile = AuthUser(
          id: userId,
          name: profile['name'] as String,
          username: profile['username'] as String,
          avatarUrl: profile['avatar_url'] as String?,
        );
      }
      // shortcut: maksimal 100 postingan per profil; ganti ke count + paging
      // kalau jumlah postingan pengguna sudah besar.
      final rows = await _client
          .from('place_feed')
          .select('id, cover_url, like_count')
          .eq('created_by', userId)
          .order('created_at', ascending: false)
          .limit(100);
      final totals = await fetchLikeTotals([userId]);

      return UserProfileData(
        name: profile['name'] as String,
        username: profile['username'] as String,
        avatarUrl: profile['avatar_url'] as String?,
        totalLikes: totals[userId] ?? 0,
        posts: [
          for (final row in rows)
            UserPostThumb(
              id: row['id'] as String,
              coverUrl: row['cover_url'] as String? ?? '',
              likeCount: (row['like_count'] as num?)?.toInt() ?? 0,
            ),
        ],
      );
    } on PostgrestException {
      throw const PlaceDataException('Gagal memuat profil. Coba lagi.');
    } catch (_) {
      throw const PlaceDataException('Gagal memuat profil. Periksa koneksi.');
    }
  }

  @override
  Future<List<AuthUser>> searchProfiles(String query) async {
    final term = query.trim().replaceFirst(RegExp(r'^@'), '').trim();
    if (term.isEmpty) return [];
    try {
      final rows = await _client.rpc(
        'search_profiles',
        params: {'p_query': term},
      );
      return [
        for (final row in rows as List)
          AuthUser(
            id: row['id'] as String,
            name: row['name'] as String,
            username: row['username'] as String,
            avatarUrl: row['avatar_url'] as String?,
          ),
      ];
    } catch (_) {
      throw const PlaceDataException('Gagal mencari pengguna. Coba lagi.');
    }
  }

  @override
  Future<void> updateMyProfile({
    required String name,
    required String username,
    Uint8List? avatar,
  }) async {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AuthRequiredException();
    final bucket = _client.storage.from('profile-avatars');
    final previousUrl = currentUser?.avatarUrl;
    String? path;
    try {
      String? url;
      if (avatar != null) {
        path = '$id/${DateTime.now().microsecondsSinceEpoch}.png';
        await bucket.uploadBinary(
          path,
          avatar,
          fileOptions: const FileOptions(contentType: 'image/png'),
        );
        url = bucket.getPublicUrl(path);
      }
      await _client
          .from('profiles')
          .update({
            'name': name.trim(),
            'username': username.trim(),
            'avatar_url': ?url,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id)
          .select('id')
          .single();
      _ownProfile = AuthUser(
        id: id,
        name: name.trim(),
        username: username.trim(),
        avatarUrl: url ?? previousUrl,
      );
      if (url != null && previousUrl != null) {
        final prefix = bucket.getPublicUrl('$id/');
        if (previousUrl.startsWith(prefix)) {
          final file = previousUrl.substring(prefix.length);
          if (RegExp(r'^\d+\.png$').hasMatch(file)) {
            try {
              await bucket.remove(['$id/$file']);
            } catch (_) {
              // Profil sudah tersimpan; foto lama boleh dibersihkan kemudian.
            }
          }
        }
      }
    } on PostgrestException catch (error) {
      if (path != null &&
          (error.code == '23505' ||
              error.code == '23514' ||
              error.code == '42501')) {
        try {
          await bucket.remove([path]);
        } catch (_) {}
      }
      if (error.code == '23505') {
        throw const PlaceDataException('Username sudah dipakai.');
      }
      throw const PlaceDataException('Profil gagal disimpan. Coba lagi.');
    } catch (_) {
      throw const PlaceDataException('Profil gagal disimpan. Periksa koneksi.');
    }
  }

  @override
  Future<LikeResult> toggleLike(String placeId) async {
    if (_client.auth.currentUser == null) {
      throw const AuthRequiredException();
    }

    try {
      final data = await _client.rpc(
        'toggle_place_like',
        params: {'p_place_id': placeId},
      );
      final result = (data as Map).cast<String, dynamic>();
      return LikeResult(
        liked: result['liked'] as bool? ?? false,
        likeCount: (result['like_count'] as num?)?.toInt() ?? 0,
      );
    } on PostgrestException catch (error) {
      if (error.code == '42501') throw const AuthRequiredException();
      if (error.code == 'P0002') {
        throw const PlaceDataException('Postingan ini tidak tersedia.');
      }
      throw const PlaceDataException('Gagal menyimpan suka. Coba lagi.');
    } catch (_) {
      throw const PlaceDataException(
        'Gagal menyimpan suka. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<Set<String>> fetchLikedPlaceIds(Iterable<String> placeIds) async {
    final ids = placeIds.toList();
    if (ids.isEmpty || _client.auth.currentUser == null) return {};

    try {
      final rows = await _client.rpc(
        'my_place_likes',
        params: {'p_place_ids': ids},
      );
      return {
        for (final row in rows as List)
          if (row is String) row,
      };
    } catch (_) {
      // RPC belum ada atau RLS menolak: tampilkan sebagai belum disukai.
      return {};
    }
  }

  @override
  Future<List<Post>> fetchFeed({
    Set<PlaceCategory> categories = const {},
    Set<Facility> facilities = const {},
    String? query,
    PostSort sort = PostSort.newest,
    int limit = 20,
    int offset = 0,
    String? userId,
    double? latitude,
    double? longitude,
    double? radiusKm,
    String? areaCode,
  }) async {
    try {
      // shortcut: enum SHOPPING belum ada di database, tambahkan saat fase tulis.
      final dbCategories = {
        for (final category in categories)
          if (category != PlaceCategory.pusatPerbelanjaan)
            _categoryToDb(category),
      };
      if (categories.isNotEmpty && dbCategories.isEmpty) return const [];

      final keyword = _safeKeyword(query);
      if (radiusKm != null || areaCode != null) {
        final rows = await _client.rpc<List<dynamic>>(
          'browse_place_feed',
          params: {
            'p_categories': categories.isEmpty ? null : dbCategories.toList(),
            'p_facilities': facilities.isEmpty
                ? null
                : [for (final facility in facilities) _facilityToDb(facility)],
            'p_query': keyword,
            'p_sort': switch (sort) {
              PostSort.newest => 'newest',
              PostSort.oldest => 'oldest',
              PostSort.mostHelpful => 'mostHelpful',
            },
            'p_limit': limit,
            'p_offset': offset,
            'p_user_id': userId,
            'p_lat': latitude,
            'p_lng': longitude,
            'p_radius_km': radiusKm,
            'p_area_code': areaCode,
          },
        );
        final posts = rows
            .cast<Map<String, dynamic>>()
            .map(postFromFeedJson)
            .toList();
        return await _withPosterLikes(posts);
      }

      var request = _client.from('place_feed').select();

      if (userId != null) request = request.eq('created_by', userId);

      if (dbCategories.isNotEmpty) {
        request = request.inFilter('category', dbCategories.toList());
      }

      // OR antar fasilitas: tampilkan tempat yang punya salah satu fasilitas.
      if (facilities.isNotEmpty) {
        request = request.overlaps('facilities', [
          for (final facility in facilities) _facilityToDb(facility),
        ]);
      }

      if (keyword != null) {
        request = request.or(
          'name.ilike.%$keyword%,description.ilike.%$keyword%',
        );
      }

      final ordered = switch (sort) {
        PostSort.newest => request.order('created_at', ascending: false),
        PostSort.oldest => request.order('created_at'),
        PostSort.mostHelpful =>
          request
              .order('like_count', ascending: false)
              .order('created_at', ascending: false),
      };

      final rows = await ordered.range(offset, offset + limit - 1);

      final posts = rows.map(postFromFeedJson).toList();
      return await _withPosterLikes(posts);
    } on PostgrestException {
      throw const PlaceDataException(
        'Gagal memuat data dari server. Coba lagi.',
      );
    } catch (_) {
      throw const PlaceDataException(
        'Gagal memuat data. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<List<Post>> _withPosterLikes(List<Post> posts) async {
    final ids = {
      for (final post in posts)
        if (post.posterId != null) post.posterId!,
    };
    if (ids.isEmpty) return posts;

    final totals = await fetchLikeTotals(ids);
    return [
      for (final post in posts)
        post.withPosterLikeTotal(totals[post.posterId] ?? 0),
    ];
  }

  @override
  Future<Map<String, int>> fetchLikeTotals(Iterable<String> userIds) async {
    final ids = userIds.toList();
    if (ids.isEmpty) return {};

    final totals = <String, int>{};
    try {
      final rows = await _client.rpc(
        'user_like_totals',
        params: {'p_user_ids': ids},
      );
      for (final row in rows as List) {
        final map = (row as Map).cast<String, dynamic>();
        totals[map['user_id'] as String] =
            (map['total_likes'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {
      // RPC belum ada / offline: badge tidak tampil, feed tetap jalan.
      totals.clear();
    }
    const previewId = String.fromEnvironment('BADGE_PREVIEW_USER_ID');
    if (kDebugMode &&
        previewId.isNotEmpty &&
        ids.contains(previewId) &&
        (totals[previewId] ?? 0) < 100) {
      totals[previewId] = 100;
    }
    return totals;
  }

  @override
  Future<List<MobileNotification>> fetchNotifications() async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthRequiredException();

    // shortcut: maksimal 50 notifikasi terbaru; tambah paging kalau perlu.
    try {
      final rows = await _client
          .from('mobile_notifications')
          .select()
          .eq('user_id', user.id)
          .order('updated_at', ascending: false)
          .limit(50);
      return [for (final row in rows) mobileNotificationFromJson(row)];
    } on SocketException {
      throw const NotificationConnectionException();
    } on PostgrestException {
      throw const PlaceDataException('Gagal memuat notifikasi. Coba lagi.');
    } catch (_) {
      throw const PlaceDataException(
        'Gagal memuat notifikasi. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<int> fetchUnreadNotificationCount() async {
    final user = _client.auth.currentUser;
    if (user == null) return 0;

    try {
      return await _client
          .from('mobile_notifications')
          .count()
          .eq('user_id', user.id)
          .isFilter('read_at', null);
    } catch (_) {
      // Badge lonceng opsional: jangan ganggu beranda kalau gagal.
      return 0;
    }
  }

  @override
  Future<void> markNotificationsRead() async {
    if (_client.auth.currentUser == null) return;

    try {
      await _client.rpc('mark_mobile_notifications_read');
    } catch (_) {
      // Gagal menandai bukan alasan menahan daftar notifikasi.
    }
  }

  @override
  Stream<void> watchNotifications() {
    final user = _client.auth.currentUser;
    if (user == null) return const Stream<void>.empty();

    late final StreamController<void> controller;
    RealtimeChannel? channel;

    controller = StreamController<void>(
      onListen: () {
        channel = _client
            .channel('mobile-notifications-${user.id}')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'mobile_notifications',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'user_id',
                value: user.id,
              ),
              callback: (_) => controller.add(null),
            )
            .subscribe();
      },
      onCancel: () async {
        final active = channel;
        channel = null;
        if (active != null) await _client.removeChannel(active);
      },
    );

    return controller.stream;
  }

  @override
  Future<void> createPost({
    required String name,
    required PlaceCategory category,
    required String description,
    required Set<Facility> facilities,
    required double latitude,
    required double longitude,
    required List<PostPhoto> photos,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthRequiredException();

    final bucket = _client.storage.from('place-photos');
    final paths = <String>[];

    try {
      final stamp = DateTime.now().microsecondsSinceEpoch;
      for (var i = 0; i < photos.length; i++) {
        final photo = photos[i];
        final path = '${user.id}/$stamp-$i.${photo.extension}';
        await bucket.uploadBinary(
          path,
          photo.bytes,
          fileOptions: FileOptions(contentType: _contentType(photo.extension)),
        );
        paths.add(path);
      }
    } catch (_) {
      await _removeUploads(paths);
      throw const PlaceDataException(
        'Gagal mengunggah foto atau menyimpan postingan. Periksa koneksi lalu coba lagi.',
      );
    }

    final FunctionResponse response;
    try {
      response = await _client.functions.invoke(
        'place-moderation',
        body: {
          'action': 'create',
          'name': name,
          'category': _categoryToDb(category),
          'description': description,
          'facilities': facilities.map(_facilityToDb).toList(),
          'latitude': latitude,
          'longitude': longitude,
          'photoPaths': paths,
        },
      );
    } on FunctionException catch (error) {
      final details = error.details;
      final code = details is Map ? details['code'] : null;
      if (error.status == 401 ||
          code == 'INVALID_POST' ||
          code == 'MODERATION_UNAVAILABLE') {
        await _removeUploads(paths);
      }
      if (error.status == 401) throw const AuthRequiredException();
      if (code == 'INVALID_POST') {
        throw const PlaceDataException('Periksa kembali isian postinganmu.');
      }
      if (code == 'MODERATION_UNAVAILABLE') {
        throw const PlaceDataException(
          'Moderasi sedang tidak tersedia. Coba lagi.',
        );
      }
      throw const PlaceDataException('Gagal menyimpan postingan. Coba lagi.');
    } catch (_) {
      // The server may have saved the post before the connection dropped.
      throw const PlaceDataException(
        'Gagal mengunggah foto atau menyimpan postingan. Periksa koneksi lalu coba lagi.',
      );
    }

    final data = response.data;
    if (data is Map && data['published'] == true) return;
    if (data is Map && data['published'] == false) {
      await _removeUploads(paths);
      throw const PlaceDataException(
        'Postingan tidak tayang karena isinya tidak relevan dengan aksesibilitas tempat.',
      );
    }
    throw const PlaceDataException('Gagal menyimpan postingan. Coba lagi.');
  }

  @override
  Future<void> reportPost(
    String placeId, {
    required List<String> reasons,
    required String note,
  }) async {
    if (_client.auth.currentUser == null) throw const AuthRequiredException();

    final FunctionResponse response;
    try {
      response = await _client.functions.invoke(
        'place-moderation',
        body: {
          'action': 'report',
          'placeId': placeId,
          'reasons': reasons,
          'note': note,
        },
      );
    } on FunctionException catch (error) {
      if (error.status == 401) throw const AuthRequiredException();
      if (error.status == 404) {
        throw const PlaceDataException('Postingan ini tidak tersedia.');
      }
      throw const PlaceDataException('Laporan gagal dikirim. Coba lagi.');
    } catch (_) {
      throw const PlaceDataException('Laporan gagal dikirim. Coba lagi.');
    }
    final data = response.data;
    if (data is! Map || data['reported'] != true) {
      throw const PlaceDataException('Laporan gagal dikirim. Coba lagi.');
    }
  }

  @override
  Future<void> deletePost(String placeId) async {
    if (_client.auth.currentUser == null) throw const AuthRequiredException();

    // URL diambil sebelum baris place_photos ikut terhapus lewat cascade.
    final urls = await fetchPhotoUrls(placeId);

    try {
      await _client.rpc('delete_place_post', params: {'p_place_id': placeId});
    } on PostgrestException catch (error) {
      if (error.code == '42501') throw const AuthRequiredException();
      if (error.code == 'P0002') {
        throw const PlaceDataException('Postingan tidak ditemukan.');
      }
      throw const PlaceDataException('Gagal menghapus postingan. Coba lagi.');
    } catch (_) {
      throw const PlaceDataException(
        'Gagal menghapus postingan. Periksa koneksi lalu coba lagi.',
      );
    }

    final paths = <String>[];
    for (final url in urls) {
      final path = _storagePath(url);
      if (path != null) paths.add(path);
    }
    await _removeUploads(paths);
  }

  Future<void> _removeUploads(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _client.storage.from('place-photos').remove(paths);
    } catch (_) {
      // Sisa file tanpa baris place_photos tidak tampil di mana pun.
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<List<String>> fetchPhotoUrls(String placeId) async {
    try {
      final rows = await _client
          .from('place_photos')
          .select('url')
          .eq('place_id', placeId)
          .order('sort_order');

      return [for (final row in rows) row['url'] as String];
    } catch (_) {
      throw const PlaceDataException('Gagal memuat foto tempat.');
    }
  }
}

String? _storagePath(String url) {
  const marker = '/place-photos/';
  final index = url.indexOf(marker);
  return index < 0 ? null : url.substring(index + marker.length);
}

String _contentType(String extension) =>
    extension == 'jpg' ? 'image/jpeg' : 'image/$extension';

String? _safeKeyword(String? query) {
  final safe = query?.trim().replaceAll(RegExp(r'[,()%]'), ' ').trim();
  return safe == null || safe.isEmpty ? null : safe;
}

MobileNotification mobileNotificationFromJson(Map<String, dynamic> json) {
  return MobileNotification(
    id: json['id'] as String,
    type: switch (json['type']) {
      'BADGE' => MobileNotificationType.badge,
      'POST_REJECTED' => MobileNotificationType.postRejected,
      'POST_REMOVED' => MobileNotificationType.postRemoved,
      _ => MobileNotificationType.like,
    },
    placeName: json['place_name'] as String? ?? '',
    coverUrl: json['cover_url'] as String? ?? '',
    actorNames:
        (json['actor_names'] as List?)?.whereType<String>().toList() ??
        const [],
    actorAvatars:
        (json['actor_avatars'] as List?)?.whereType<String>().toList() ??
        const [],
    likeTotal: (json['like_total'] as num?)?.toInt() ?? 0,
    level: (json['level'] as num?)?.toInt() ?? 0,
  );
}

Post postFromFeedJson(Map<String, dynamic> json) {
  final facilities = (json['facilities'] as List?)
      ?.whereType<String>()
      .map(_facilityFromDb)
      .whereType<Facility>();

  return Post(
    id: json['id'] as String,
    placeName: json['name'] as String? ?? '',
    posterName: json['poster_name'] as String? ?? 'Pengguna',
    category: _categoryFromDb(json['category'] as String?),
    story: json['description'] as String? ?? '',
    coverImageUrl: json['cover_url'] as String? ?? '',
    likeCount: (json['like_count'] as num?)?.toInt() ?? 0,
    facilities: facilities?.toList() ?? const [],
    postedAt:
        DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    posterId: json['created_by'] as String?,
    posterAvatarUrl: json['poster_avatar_url'] as String?,
  );
}

String _categoryToDb(PlaceCategory category) => switch (category) {
  PlaceCategory.wisata => 'WISATA',
  PlaceCategory.kuliner => 'KULINER',
  PlaceCategory.transportasi => 'TRANSPORTASI',
  PlaceCategory.ibadah => 'IBADAH',
  PlaceCategory.fasilitasUmum => 'FASILITAS_UMUM',
  PlaceCategory.fasilitasKesehatan => 'KESEHATAN',
  PlaceCategory.pusatPerbelanjaan => 'SHOPPING',
  PlaceCategory.lainnya => 'LAINNYA',
};

PlaceCategory _categoryFromDb(String? value) => switch (value) {
  'WISATA' => PlaceCategory.wisata,
  'KULINER' => PlaceCategory.kuliner,
  'TRANSPORTASI' => PlaceCategory.transportasi,
  'IBADAH' => PlaceCategory.ibadah,
  'FASILITAS_UMUM' => PlaceCategory.fasilitasUmum,
  'KESEHATAN' => PlaceCategory.fasilitasKesehatan,
  'SHOPPING' => PlaceCategory.pusatPerbelanjaan,
  _ => PlaceCategory.lainnya,
};

String _facilityToDb(Facility facility) => switch (facility) {
  Facility.ramp => 'ramp',
  Facility.lift => 'lift',
  Facility.accessibleToilet => 'accessible-toilet',
  Facility.guidingBlock => 'guiding-block',
  Facility.accessibleParking => 'accessible-parking',
};

Facility? _facilityFromDb(String value) => switch (value) {
  'ramp' => Facility.ramp,
  'lift' => Facility.lift,
  'accessible-toilet' => Facility.accessibleToilet,
  'guiding-block' => Facility.guidingBlock,
  'accessible-parking' => Facility.accessibleParking,
  _ => null,
};
