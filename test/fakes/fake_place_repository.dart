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
);

class FakePlaceRepository implements PlaceRepository {
  const FakePlaceRepository({this.posts = const [], this.photoUrls = const []});

  final List<Post> posts;
  final List<String> photoUrls;

  @override
  Future<List<Post>> fetchFeed({
    PlaceCategory? category,
    Facility? facility,
    String? query,
    int limit = 20,
    int offset = 0,
  }) async => posts;

  @override
  Future<List<String>> fetchPhotoUrls(String placeId) async => photoUrls;
}
