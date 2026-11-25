import 'package:flutter_test/flutter_test.dart';
import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('preview badge hanya menaikkan total akun yang dipilih', () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient(
        (request) async => http.Response(
          '[{"user_id":"preview-user","total_likes":1},'
          '{"user_id":"other-user","total_likes":12}]',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    addTearDown(client.dispose);
    const previewId = String.fromEnvironment('BADGE_PREVIEW_USER_ID');
    final totals = await SupabasePlaceRepository(client)
        .fetchLikeTotals(['preview-user', 'other-user']);

    expect(totals['preview-user'], previewId == 'preview-user' ? 100 : 1);
    expect(totals['other-user'], 12);
  });

  test('postFromFeedJson memetakan field dan fallback nilai tak dikenal', () {
    final post = postFromFeedJson({
      'id': '1',
      'name': 'Taman',
      'description': 'Cerita tempat.',
      'category': 'UNKNOWN',
      'poster_name': 'Dinda',
      'poster_avatar_url': 'https://example.com/profile.png',
      'cover_url': null,
      'like_count': 12,
      'facilities': ['ramp', 'wide-entrance'],
      'created_at': '2026-11-02T00:00:00Z',
    });

    expect(post.placeName, 'Taman');
    expect(post.posterName, 'Dinda');
    expect(
      post.withLikeCount(3).withPosterLikeTotal(25).posterAvatarUrl,
      'https://example.com/profile.png',
    );
    expect(post.category, PlaceCategory.lainnya);
    expect(post.facilities, [Facility.ramp]);
    expect(post.likeCount, 12);
    expect(post.coverImageUrl, '');
  });
}
