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
    this.latitude,
    this.longitude,
    this.posterId,
    this.posterAvatarUrl,
    this.posterLikeTotal,
  });

  final String id;
  final String placeName;
  final String posterName;

  /// Akun pembuat postingan. Dipakai untuk mengambil total like pemiliknya.
  final String? posterId;
  final String? posterAvatarUrl;

  /// Akumulasi like seluruh postingan pemilik. `null` bila belum diketahui.
  final int? posterLikeTotal;
  final PlaceCategory category;
  final String story;
  final String coverImageUrl;
  final int likeCount;
  final List<Facility> facilities;
  final DateTime postedAt;

  /// Foto tambahan selain sampul. Sampul selalu jadi foto pertama galeri.
  final List<String> imageUrls;

  /// Titik peta tempat. `null` bila postingan belum punya koordinat.
  final double? latitude;
  final double? longitude;

  bool get hasCoordinate => latitude != null && longitude != null;

  /// Galeri untuk carousel di halaman detail.
  List<String> get gallery => [coverImageUrl, ...imageUrls];

  Post withLikeCount(int value) => Post(
    id: id,
    placeName: placeName,
    posterName: posterName,
    category: category,
    story: story,
    coverImageUrl: coverImageUrl,
    likeCount: value,
    facilities: facilities,
    postedAt: postedAt,
    imageUrls: imageUrls,
    latitude: latitude,
    longitude: longitude,
    posterId: posterId,
    posterLikeTotal: posterLikeTotal,
    posterAvatarUrl: posterAvatarUrl,
  );

  Post withPosterLikeTotal(int value) => Post(
    id: id,
    placeName: placeName,
    posterName: posterName,
    category: category,
    story: story,
    coverImageUrl: coverImageUrl,
    likeCount: likeCount,
    facilities: facilities,
    postedAt: postedAt,
    imageUrls: imageUrls,
    latitude: latitude,
    longitude: longitude,
    posterId: posterId,
    posterLikeTotal: value,
    posterAvatarUrl: posterAvatarUrl,
  );
}
