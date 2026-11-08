import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:hci_flutter/models/post.dart';

final samplePost = Post(
  id: 'taman-suropati',
  placeName: 'Taman Suropati',
  posterName: 'Dinda Prameswari',
  category: PlaceCategory.wisata,
  story:
      'Jalur masuknya landai dan guiding block tersedia dari trotoar '
      'sampai area taman. Toilet aksesibel ada di sisi utara.',
  coverImageUrl: 'https://example.com/foto.jpg',
  likeCount: 128,
  facilities: [Facility.ramp, Facility.guidingBlock, Facility.accessibleToilet],
  postedAt: DateTime(2026, 10, 28),
  imageUrls: ['https://example.com/foto-2.jpg'],
  latitude: -6.221655,
  longitude: 106.907398,
);

class FakePlaceRepository implements PlaceRepository {
  FakePlaceRepository({this.posts = const [], this.photoUrls = const []});

  final List<Post> posts;
  final List<String> photoUrls;

  /// Nilai dari pemanggilan terakhir, dipakai test untuk memeriksa filter.
  PostSort? lastSort;
  Set<PlaceCategory>? lastCategories;
  Set<Facility>? lastFacilities;

  @override
  Future<List<Post>> fetchFeed({
    Set<PlaceCategory> categories = const {},
    Set<Facility> facilities = const {},
    String? query,
    PostSort sort = PostSort.newest,
    int limit = 20,
    int offset = 0,
  }) async {
    lastSort = sort;
    lastCategories = categories;
    lastFacilities = facilities;
    return posts;
  }

  @override
  Future<List<String>> fetchPhotoUrls(String placeId) async => photoUrls;
}
