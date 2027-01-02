import 'package:material_ui/material_ui.dart';

/// The llama mascot on a circle of the palette's primary container. It is
/// decorative, so it is left out of semantics.
class MascotImage extends StatelessWidget {
  const MascotImage({required this.size, super.key});

  static const asset = 'assets/images/mascot/llamita.webp';

  /// The artwork's width and height; the circle is a little smaller, so the
  /// ears reach above it.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 0.86,
            height: size * 0.86,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
          ),
          Image.asset(
            asset,
            width: size,
            height: size,
            filterQuality: FilterQuality.medium,
          ),
        ],
      ),
    ),
  );
}
