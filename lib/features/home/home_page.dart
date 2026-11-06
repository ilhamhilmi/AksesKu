import 'package:flutter/material.dart';

import '../../design_system/app_colors.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/app_typography.dart';
import '../../models/facility.dart';
import '../../models/place_category.dart';
import '../../models/post.dart';
import '../../widgets/post_card.dart';
import '../detail/place_detail_page.dart';

/// Beranda: timeline postingan orang lain.
///
/// Data masih contoh (belum ada Supabase). Like hanya tersimpan di memori
/// sampai auth + data layer dibuat.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static final _posts = <Post>[
    Post(
      id: 'taman-suropati',
      placeName: 'Taman Suropati',
      posterName: 'Dinda Prameswari',
      category: PlaceCategory.wisata,
      story:
          'Jalur masuknya landai dan guiding block tersedia dari trotoar '
          'sampai area taman. Toilet aksesibel ada di sisi utara.',
      coverImageUrl: 'https://picsum.photos/seed/rangkul-taman/800/600',
      likeCount: 128,
      facilities: [
        Facility.ramp,
        Facility.guidingBlock,
        Facility.accessibleToilet,
      ],
      postedAt: DateTime(2026, 10, 28),
      imageUrls: [
        'https://picsum.photos/seed/rangkul-taman-2/800/600',
        'https://picsum.photos/seed/rangkul-taman-3/800/600',
      ],
    ),
    Post(
      id: 'kopi-tuku-kemang',
      placeName: 'Kopi Tuku Kemang',
      posterName: 'Bagas Pratama',
      category: PlaceCategory.kuliner,
      story:
          'Ramp ada di pintu samping dan meja bar cukup rendah untuk pengguna '
          'kursi roda. Toilet belum aksesibel.',
      coverImageUrl: 'https://picsum.photos/seed/rangkul-kopi/800/600',
      likeCount: 64,
      facilities: [Facility.ramp],
      postedAt: DateTime(2026, 10, 30),
      imageUrls: [
        'https://picsum.photos/seed/rangkul-kopi-2/800/600',
        'https://picsum.photos/seed/rangkul-kopi-3/800/600',
      ],
    ),
    Post(
      id: 'mrt-bundaran-hi',
      placeName: 'Stasiun MRT Bundaran HI',
      posterName: 'Rani Kusuma',
      category: PlaceCategory.transportasi,
      story:
          'Lift menuju peron berfungsi dan guiding block jelas sampai pintu '
          'kereta. Petugas siap membantu saat jam sibuk.',
      coverImageUrl: 'https://picsum.photos/seed/rangkul-mrt/800/600',
      likeCount: 210,
      facilities: [
        Facility.lift,
        Facility.guidingBlock,
        Facility.accessibleToilet,
      ],
      postedAt: DateTime(2026, 10, 31),
      imageUrls: [
        'https://picsum.photos/seed/rangkul-mrt-2/800/600',
        'https://picsum.photos/seed/rangkul-mrt-3/800/600',
      ],
    ),
    Post(
      id: 'masjid-istiqlal',
      placeName: 'Masjid Istiqlal',
      posterName: 'Fajar Nugroho',
      category: PlaceCategory.ibadah,
      story:
          'Pintu masuk lebar dan ada ramp. Area wudu punya bilik yang bisa '
          'dijangkau pengguna kursi roda.',
      coverImageUrl: 'https://picsum.photos/seed/rangkul-istiqlal/800/600',
      likeCount: 89,
      facilities: [
        Facility.ramp,
        Facility.accessibleToilet,
        Facility.accessibleParking,
      ],
      postedAt: DateTime(2026, 11, 1),
      imageUrls: [
        'https://picsum.photos/seed/rangkul-istiqlal-2/800/600',
        'https://picsum.photos/seed/rangkul-istiqlal-3/800/600',
      ],
    ),
    Post(
      id: 'mall-kelapa-gading',
      placeName: 'Mall Kelapa Gading',
      posterName: 'Sinta Maharani',
      category: PlaceCategory.pusatPerbelanjaan,
      story:
          'Lift utama luas, toilet aksesibel di setiap lantai, dan parkir '
          'khusus dekat lobi utama.',
      coverImageUrl: 'https://picsum.photos/seed/rangkul-mall/800/600',
      likeCount: 152,
      facilities: [
        Facility.lift,
        Facility.accessibleToilet,
        Facility.accessibleParking,
      ],
      postedAt: DateTime(2026, 11, 1),
      imageUrls: [
        'https://picsum.photos/seed/rangkul-mall-2/800/600',
        'https://picsum.photos/seed/rangkul-mall-3/800/600',
      ],
    ),
    Post(
      id: 'rsud-cengkareng',
      placeName: 'RSUD Cengkareng',
      posterName: 'Yoga Saputra',
      category: PlaceCategory.fasilitasKesehatan,
      story:
          'Pendaftaran punya jalur prioritas dan ramp menuju poli cukup '
          'landai. Lift terasa sempit saat ramai.',
      coverImageUrl: 'https://picsum.photos/seed/rangkul-rsud/800/600',
      likeCount: 47,
      facilities: [Facility.ramp, Facility.lift, Facility.accessibleParking],
      postedAt: DateTime(2026, 11, 2),
      imageUrls: [
        'https://picsum.photos/seed/rangkul-rsud-2/800/600',
        'https://picsum.photos/seed/rangkul-rsud-3/800/600',
      ],
    ),
  ];

  final Set<String> _likedIds = {};

  void _toggleLike(String id) {
    setState(() {
      if (!_likedIds.remove(id)) _likedIds.add(id);
    });
  }

  // TODO: muat ulang feed dari Supabase.
  Future<void> _refresh() {
    return Future<void>.delayed(const Duration(milliseconds: 500));
  }

  void _placeholder(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openDetail(Post post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaceDetailPage(
          post: post,
          initiallyLiked: _likedIds.contains(post.id),
          onLikeChanged: (liked) {
            setState(() {
              if (liked) {
                _likedIds.add(post.id);
              } else {
                _likedIds.remove(post.id);
              }
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ColoredBox(
      color: AppColors.canvas,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _HomeHeader(
              onNotifications: () => _placeholder('Notifikasi segera hadir.'),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                color: AppColors.primary700,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    AppSpacing.hero + AppSpacing.section + bottomInset,
                  ),
                  itemCount: _posts.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.lg),
                  itemBuilder: (context, index) {
                    final post = _posts[index];
                    return PostCard(
                      post: post,
                      isLiked: _likedIds.contains(post.id),
                      onLike: () => _toggleLike(post.id),
                      onDetail: () => _openDetail(post),
                      onNavigate: () =>
                          _placeholder('Navigasi ke ${post.placeName}…'),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onNotifications});

  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text('Rangkul', style: AppTypography.brand),
            Positioned(
              right: 0,
              child: IconButton(
                onPressed: onNotifications,
                tooltip: 'Notifikasi',
                color: AppColors.ink,
                icon: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
