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
    required this.posterName,
    required this.category,
    required this.story,
    required this.coverImageUrl,
    required this.likeCount,
    required this.facilities,
    required this.postedAt,
    this.imageUrls = const [],
  });

  final String id;
  final String placeName;
  final String posterName;
  final PlaceCategory category;
  final String story;
  final String coverImageUrl;
  final int likeCount;
  final List<Facility> facilities;
  final DateTime postedAt;

  /// Foto tambahan selain sampul. Sampul selalu jadi foto pertama galeri.
  final List<String> imageUrls;

  /// Galeri untuk carousel di halaman detail.
  List<String> get gallery => [coverImageUrl, ...imageUrls];
}
