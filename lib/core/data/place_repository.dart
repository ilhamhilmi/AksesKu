import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/facility.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';

/// Urutan hasil pencarian.
enum PostSort { newest, oldest, mostHelpful }

/// Akses baca tempat dari Supabase.
abstract interface class PlaceRepository {
  Future<List<Post>> fetchFeed({
    Set<PlaceCategory> categories,
    Set<Facility> facilities,
    String? query,
    PostSort sort,
    int limit,
    int offset,
  });

  Future<List<String>> fetchPhotoUrls(String placeId);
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

      return rows.map(postFromFeedJson).toList();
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
