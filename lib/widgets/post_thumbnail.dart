import 'package:material_ui/material_ui.dart';

import 'skeleton.dart';

class PostThumbnail extends StatelessWidget {
  const PostThumbnail({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainer,
      child: Center(
        child: Icon(Icons.image_outlined, color: scheme.onSurfaceVariant),
      ),
    );
    return url.isEmpty
        ? placeholder
        : Image.network(
            url,
            fit: BoxFit.cover,
            frameBuilder: SkeletonBlock.imageFrame,
            errorBuilder: (_, _, _) => placeholder,
          );
  }
}
