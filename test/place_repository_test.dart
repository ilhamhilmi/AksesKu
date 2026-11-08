import 'package:flutter_test/flutter_test.dart';
import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';

void main() {
  test('postFromFeedJson memetakan field dan fallback nilai tak dikenal', () {
    final post = postFromFeedJson({
      'id': '1',
      'name': 'Taman',
      'description': 'Cerita tempat.',
      'category': 'UNKNOWN',
      'poster_name': 'Dinda',
      'cover_url': null,
      'like_count': 12,
      'facilities': ['ramp', 'wide-entrance'],
      'created_at': '2026-11-02T00:00:00Z',
    });

    expect(post.placeName, 'Taman');
    expect(post.posterName, 'Dinda');
    expect(post.category, PlaceCategory.lainnya);
    expect(post.facilities, [Facility.ramp]);
    expect(post.likeCount, 12);
    expect(post.coverImageUrl, '');
  });
}
