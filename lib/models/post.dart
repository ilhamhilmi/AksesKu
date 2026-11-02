import 'facility.dart';
import 'place_category.dart';

/// Satu postingan = satu tempat = satu titik peta.
///
/// Baru field yang dipakai kartu timeline. Field lain (rating, foto tambahan,
/// koordinat) ditambahkan saat data layer dibuat.
class Post {
  const Post({
    required this.id,
    required this.placeName,
    required this.category,
    required this.story,
    required this.coverImageUrl,
    required this.likeCount,
    required this.facilities,
    required this.postedAt,
  });

  final String id;
  final String placeName;
  final PlaceCategory category;
  final String story;
  final String coverImageUrl;
  final int likeCount;
  final List<Facility> facilities;
  final DateTime postedAt;
}
