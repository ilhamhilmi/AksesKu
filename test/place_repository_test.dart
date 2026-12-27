import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hci_flutter/core/data/place_repository.dart';
import 'package:hci_flutter/models/facility.dart';
import 'package:hci_flutter/models/place_category.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'komentar memuat avatar dan badge pengomentar dalam satu batch',
    () async {
      const authorId = 'comment-author';
      var badgeCalls = 0;
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-key',
        httpClient: MockClient((request) async {
          final Object data;
          if (request.url.path.endsWith('/user_like_totals')) {
            badgeCalls++;
            expect(jsonDecode(request.body)['p_user_ids'], [authorId]);
            data = [
              {'user_id': authorId, 'total_likes': 50},
            ];
          } else {
            expect(
              request.url.queryParameters['select'],
              contains('avatar_url'),
            );
            final row = {
              'id': 'comment-1',
              'author_id': authorId,
              'body': 'Jalur masuknya landai.',
              'created_at': '2026-11-28T00:00:00Z',
              'profiles': {
                'name': 'Dinda',
                'avatar_url': 'https://example.com/avatar.png',
              },
            };
            data = [row, row];
          }
          return http.Response(
            jsonEncode(data),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);

      final comments = await SupabasePlaceRepository(client)
          .fetchComments('place');
      expect(comments.map((comment) => comment.avatarUrl), [
        'https://example.com/avatar.png',
        'https://example.com/avatar.png',
      ]);
      expect(comments.map((comment) => comment.authorLikeTotal), [50, 50]);
      expect(badgeCalls, 1);
    },
  );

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

  test('filter lokasi dan area memakai RPC browse_place_feed', () async {
    final bodies = <Map<String, dynamic>>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        expect(request.url.path, endsWith('/rpc/browse_place_feed'));
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(
          jsonEncode([
            {
              'id': 'place-1',
              'name': 'Taman',
              'description': 'Cerita tempat.',
              'category': 'WISATA',
              'poster_name': 'Dinda',
              'poster_avatar_url': null,
              'cover_url': null,
              'like_count': 3,
              'facilities': ['ramp'],
              'created_at': '2026-11-02T00:00:00Z',
              'latitude': -6.2,
              'longitude': 106.9,
              'created_by': null,
            },
          ]),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);
    final repository = SupabasePlaceRepository(client);

    final nearby = await repository.fetchFeed(
      categories: {PlaceCategory.wisata},
      facilities: {Facility.ramp},
      query: 'taman',
      sort: PostSort.mostHelpful,
      limit: 10,
      offset: 5,
      latitude: -6.2,
      longitude: 106.9,
      radiusKm: 25,
    );
    final area = await repository.fetchFeed(limit: 20, areaCode: '31.71');

    expect(nearby.single.placeName, 'Taman');
    expect(area.single.placeName, 'Taman');
    expect(bodies[0], {
      'p_categories': ['WISATA'],
      'p_facilities': ['ramp'],
      'p_query': 'taman',
      'p_sort': 'mostHelpful',
      'p_limit': 10,
      'p_offset': 5,
      'p_user_id': null,
      'p_lat': -6.2,
      'p_lng': 106.9,
      'p_radius_km': 25,
      'p_area_code': null,
    });
    expect(bodies[1]['p_area_code'], '31.71');
    expect(bodies[1]['p_radius_km'], isNull);
    expect(bodies[1]['p_lat'], isNull);
    expect(bodies[1]['p_categories'], isNull);
  });
}
