import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

Widget themedMapTile(BuildContext context, Widget tile, TileImage image) {
  if (Theme.of(context).brightness == Brightness.light) return tile;

  // Transform only the raster tiles, leaving route and marker colors intact.
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix([
      -0.55,
      -0.20,
      -0.10,
      0,
      235,
      -0.15,
      -0.55,
      -0.15,
      0,
      241,
      -0.15,
      -0.20,
      -0.50,
      0,
      250,
      0,
      0,
      0,
      1,
      0,
    ]),
    child: tile,
  );
}
