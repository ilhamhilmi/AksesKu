import 'dart:typed_data';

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
  FakePlaceRepository({
    this.posts = const [],
    this.photoUrls = const [],
    this.notifications = const [],
    this.unreadNotifications = 0,
    this.notificationChanges,
    Set<String> likedIds = const {},
    this.authUser = const AuthUser(
      id: 'user-1',
      name: 'Dinda Prameswari',
      username: 'dinda.p',
    ),
  }) : likedIds = {...likedIds};

  final List<Post> posts;
  final List<String> photoUrls;
  final List<MobileNotification> notifications;
  int unreadNotifications;
  final Stream<void>? notificationChanges;
  final Set<String> likedIds;
  AuthUser authUser;
  final _comments = <String, List<PlaceComment>>{};
  int _nextComment = 0;
  bool failCommentSend = false;

  @override
  Future<List<PlaceComment>> fetchComments(String placeId) async =>
      List.of(_comments[placeId] ?? const []);

  @override
  Future<PlaceComment> sendComment(String placeId, String text) async {
    if (failCommentSend) {
      throw const PlaceDataException('Komentar gagal dikirim. Coba lagi.');
    }
    final comment = PlaceComment(
      id: '${_nextComment++}',
      authorId: authUser.id,
      author: authUser.name,
      text: text,
      createdAt: DateTime(2026, 11, 28),
    );
    (_comments[placeId] ??= []).add(comment);
    return comment;
  }

  @override
  Future<void> deleteComment(String commentId) async {
    for (final comments in _comments.values) {
      comments.removeWhere(
        (comment) =>
            comment.id == commentId && comment.authorId == currentUser?.id,
      );
    }
  }

  @override
  Future<List<Post>> fetchLikedPosts({
    required int limit,
    required int offset,
  }) async => posts
      .where((post) => likedIds.contains(post.id))
      .skip(offset)
      .take(limit)
      .toList();

  @override
  Future<List<CommentActivity>> fetchCommentActivity({
    required int limit,
    required int offset,
  }) async {
    final items = [
      for (final post in posts)
        for (final comment in _comments[post.id] ?? const <PlaceComment>[])
          if (comment.authorId == currentUser?.id)
            (post: post, comment: comment, liked: likedIds.contains(post.id)),
    ];
    items.sort((a, b) => b.comment.createdAt.compareTo(a.comment.createdAt));
    return items.skip(offset).take(limit).toList();
  }

  final otherUser = const AuthUser(
    id: 'user-2',
    name: 'Rani Putri',
    username: 'rani',
  );

  bool signedIn = true;

  /// Nilai dari pemanggilan terakhir, dipakai test untuk memeriksa filter.
  PostSort? lastSort;
  Set<PlaceCategory>? lastCategories;
  Set<Facility>? lastFacilities;
  double? lastLatitude;
  double? lastLongitude;
  double? lastRadiusKm;
  String? lastAreaCode;
  int fetchCalls = 0;

  @override
  AuthUser? get currentUser => signedIn ? authUser : null;

  @override
  Future<List<Post>> fetchFeed({
    Set<PlaceCategory> categories = const {},
    Set<Facility> facilities = const {},
    String? query,
    PostSort sort = PostSort.newest,
    int limit = 20,
    int offset = 0,
    String? userId,
    double? latitude,
    double? longitude,
    double? radiusKm,
    String? areaCode,
  }) async {
    fetchCalls++;
    lastSort = sort;
    lastCategories = categories;
    lastFacilities = facilities;
    lastLatitude = latitude;
    lastLongitude = longitude;
    lastRadiusKm = radiusKm;
    lastAreaCode = areaCode;
    if (userId == null) return posts;
    return [
      for (final post in posts)
        if (post.posterId == userId) post,
    ];
  }

  @override
  Future<List<String>> fetchPhotoUrls(String placeId) async => photoUrls;

  @override
  Future<UserProfileData> fetchUserProfile(String userId) async {
    final user = userId == authUser.id ? authUser : otherUser;
    final userPosts = posts.where(
      (post) => (post.posterId ?? authUser.id) == userId,
    );
    return UserProfileData(
      name: user.name,
      username: user.username,
      avatarUrl: user.avatarUrl,
      totalLikes: userPosts.fold(0, (total, post) => total + post.likeCount),
      posts: [
        for (final post in userPosts)
          UserPostThumb(
            id: post.id,
            coverUrl: post.coverImageUrl,
            likeCount: post.likeCount,
          ),
      ],
    );
  }

  @override
  Future<List<AuthUser>> searchProfiles(String query) async {
    final term = query.toLowerCase().replaceFirst(RegExp(r'^@'), '');
    return [
      for (final user in [authUser, otherUser])
        if (user.username.toLowerCase().contains(term) ||
            user.name.toLowerCase().contains(term))
          user,
    ];
  }

  @override
  Future<void> updateMyProfile({
    required String name,
    required String username,
    Uint8List? avatar,
  }) async {
    if (username.toLowerCase() == otherUser.username) {
      throw const PlaceDataException('Username sudah dipakai.');
    }
    authUser = AuthUser(
      id: authUser.id,
      name: name,
      username: username,
      avatarUrl: authUser.avatarUrl,
    );
  }

  @override
  Future<LikeResult> toggleLike(String placeId) async {
    final liked = !likedIds.remove(placeId);
    if (liked) likedIds.add(placeId);
    final post = posts.firstWhere(
      (item) => item.id == placeId,
      orElse: () => samplePost,
    );
    return LikeResult(
      liked: liked,
      likeCount: post.likeCount + (liked ? 1 : 0),
    );
  }

  @override
  Future<Set<String>> fetchLikedPlaceIds(Iterable<String> placeIds) async {
    if (!signedIn) return {};
    return likedIds.intersection(placeIds.toSet());
  }

  @override
  Future<Map<String, int>> fetchLikeTotals(Iterable<String> userIds) async {
    final total = posts.fold(0, (sum, post) => sum + post.likeCount);
    return {for (final id in userIds) id: total};
  }

  @override
  Future<List<MobileNotification>> fetchNotifications() async {
    if (!signedIn) throw const AuthRequiredException();
    return notifications;
  }

  @override
  Future<int> fetchUnreadNotificationCount() async {
    if (!signedIn) return 0;
    return unreadNotifications;
  }

  @override
  Future<void> markNotificationsRead() async {
    unreadNotifications = 0;
  }

  @override
  Stream<void> watchNotifications() =>
      notificationChanges ?? const Stream<void>.empty();

  /// Nilai dari pemanggilan createPost terakhir, dipakai test.
  String? lastPostName;
  PlaceCategory? lastPostCategory;
  String? lastPostDescription;
  Set<Facility>? lastPostFacilities;
  double? lastPostLatitude;
  double? lastPostLongitude;
  List<PostPhoto>? lastPostPhotos;

  @override
  Future<void> createPost({
    required String name,
    required PlaceCategory category,
    required String description,
    required Set<Facility> facilities,
    required double latitude,
    required double longitude,
    required List<PostPhoto> photos,
  }) async {
    lastPostName = name;
    lastPostCategory = category;
    lastPostDescription = description;
    lastPostFacilities = facilities;
    lastPostLatitude = latitude;
    lastPostLongitude = longitude;
    lastPostPhotos = photos;
  }

  ({String placeId, List<String> reasons, String note})? lastReport;
  PlaceDataException? reportError;

  @override
  Future<void> reportPost(
    String placeId, {
    required List<String> reasons,
    required String note,
  }) async {
    if (reportError case final error?) throw error;
    lastReport = (placeId: placeId, reasons: reasons, note: note);
  }

  /// ID dari pemanggilan deletePost terakhir, dipakai test.
  String? lastDeletedId;
  @override
  Future<void> deletePost(String placeId) async {
    lastDeletedId = placeId;
  }

  @override
  Future<void> signOut() async {
    signedIn = false;
  }
}
