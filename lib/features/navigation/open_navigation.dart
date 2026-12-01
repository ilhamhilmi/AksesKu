import 'package:material_ui/material_ui.dart';

import '../../models/post.dart';
import '../../models/route.dart';
import 'navigation_page.dart';
import '../../l10n/l10n.dart';

/// Buka halaman Navigasi menuju tempat pada [post].
///
/// Bila koordinat belum ada, tampilkan pesan singkat supaya tombol tidak
/// terlihat rusak.
void openNavigationForPost(BuildContext context, Post post) {
  final latitude = post.latitude;
  final longitude = post.longitude;

  if (latitude == null || longitude == null) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            context.strings.coordinatesUnavailable((post.placeName).toString()),
          ),
        ),
      );
    return;
  }

  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NavigationPage(
        destination: RouteDestination(
          label: post.placeName,
          coordinate: Coordinate(latitude: latitude, longitude: longitude),
        ),
        category: post.category,
      ),
    ),
  );
}
