import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../domain/category_options.dart';

/// The bundled artwork for a category icon key; unknown keys use the generic one.
String categoryIconAsset(String iconKey) {
  final key = CategoryOptions.iconKeys.contains(iconKey) ? iconKey : 'category';
  return 'assets/images/categories/$key.svg';
}

class CategoryIcon extends StatelessWidget {
  const CategoryIcon({required this.iconKey, required this.size, super.key});

  final String iconKey;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    categoryIconAsset(iconKey),
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

/// A category's artwork on a tile tinted with its color, or on a white one in a
/// row that has the [rowTint]. The tile stays light in dark mode so that the
/// dark outlines remain visible.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    required this.iconKey,
    required this.colorArgb,
    this.radius = 20,
    this.onTintedRow = false,
    super.key,
  });

  final String iconKey;
  final int colorArgb;

  /// Half the tile's width.
  final double radius;
  final bool onTintedRow;

  static Color tint(int colorArgb) =>
      Color.lerp(Colors.white, Color(colorArgb), 0.35)!;

  /// The fill of a transaction or due-entry row. Weaker light tints vanish into
  /// the page. Muted text and the plain amount colors are too faint on it.
  static Color rowTint(ColorScheme colors, int colorArgb) => Color.lerp(
    colors.surface,
    Color(colorArgb),
    colors.brightness == Brightness.dark ? 0.16 : 0.3,
  )!;

  @override
  Widget build(BuildContext context) => Container(
    width: radius * 2,
    height: radius * 2,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: onTintedRow ? Colors.white : tint(colorArgb),
      borderRadius: BorderRadius.circular(radius * 0.6),
    ),
    child: CategoryIcon(iconKey: iconKey, size: radius * 1.5),
  );
}
