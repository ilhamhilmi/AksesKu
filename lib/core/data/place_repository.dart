import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/facility.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';

/// Urutan hasil pencarian.
enum PostSort { newest, oldest, mostHelpful }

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
    this.avatarUrl,
    this.posts = const [],
    this.totalLikes = 0,
  });

  final String name;
  final String? avatarUrl;
  final List<UserPostThumb> posts;

  /// Akumulasi like seluruh postingan, dari RPC (tidak dibatasi 100 thumb).
  final int totalLikes;

  int get postCount => posts.length;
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
  });

  Future<List<String>> fetchPhotoUrls(String placeId);

  Future<UserProfileData> fetchUserProfile(String userId);

  Future<LikeResult> toggleLike(String placeId);

  Future<Set<String>> fetchLikedPlaceIds(Iterable<String> placeIds);

  /// Total like per pembuat postingan. Gagal = map kosong (badge tidak tampil).
  Future<Map<String, int>> fetchLikeTotals(Iterable<String> userIds);

  Future<void> signOut();
}

class PlaceDataException implements Exception {
  const PlaceDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SupabasePlaceRepository implements PlaceRepository {
  const SupabasePlaceRepository(this._client);

  final SupabaseClient _client;

  @override
  AuthUser? get currentUser {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final metadata = user.userMetadata ?? const {};
    final email = user.email ?? '';
    final emailName = email.split('@').first;
    final name = (metadata['name'] as String?)?.trim();
    final username = (metadata['username'] as String?)?.trim();
    final avatarUrl = (metadata['avatar_url'] as String?)?.trim();

    final fallbackName = emailName.isEmpty ? 'Pengguna Rangkul' : emailName;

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
          .from('profiles')
          .select('name, avatar_url')
          .eq('id', userId)
          .maybeSingle();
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
        name: profile?['name'] as String? ?? '',
        avatarUrl: profile?['avatar_url'] as String?,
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
  }) async {
    try {
      var request = _client.from('place_feed').select();

      if (categories.isNotEmpty) {
        // shortcut: enum SHOPPING belum ada di database, tambahkan saat fase tulis.
        final values = {
          for (final category in categories)
            if (category != PlaceCategory.pusatPerbelanjaan)
              _categoryToDb(category),
        };
        if (values.isEmpty) return const [];
        request = request.inFilter('category', values.toList());
      }

      // OR antar fasilitas: tampilkan tempat yang punya salah satu fasilitas.
      if (facilities.isNotEmpty) {
        request = request.overlaps('facilities', [
          for (final facility in facilities) _facilityToDb(facility),
        ]);
      }

      final keyword = _safeKeyword(query);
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

    try {
      final rows = await _client.rpc(
        'user_like_totals',
        params: {'p_user_ids': ids},
      );
      final totals = <String, int>{};
      for (final row in rows as List) {
        final map = (row as Map).cast<String, dynamic>();
        totals[map['user_id'] as String] =
            (map['total_likes'] as num?)?.toInt() ?? 0;
      }
      return totals;
    } catch (_) {
      // RPC belum ada / offline: badge tidak tampil, feed tetap jalan.
      return {};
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

String? _safeKeyword(String? query) {
  final safe = query?.trim().replaceAll(RegExp(r'[,()%]'), ' ').trim();
  return safe == null || safe.isEmpty ? null : safe;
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
