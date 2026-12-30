import 'package:material_ui/material_ui.dart';

/// Swipes [child] left to delete it, over a rounded error background. The row
/// snaps back unless [onDelete] removes it.
///
/// The background is drawn here because [Dismissible] clips its own to a
/// straight edge, which leaves gaps beside the child's rounded corners.
class SwipeToDelete extends StatefulWidget {
  const SwipeToDelete({
    required this.dismissibleKey,
    required this.onDelete,
    required this.child,
    super.key,
  });

  final Key dismissibleKey;
  final Future<void> Function() onDelete;
  final Widget child;

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<SwipeToDelete> {
  bool _swiping = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        if (_swiping)
          Positioned.fill(
            child: DecoratedBox(
              key: const Key('swipe-delete-background'),
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 24),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
            ),
          ),
        Dismissible(
          key: widget.dismissibleKey,
          direction: DismissDirection.endToStart,
          onUpdate: (details) {
            final swiping = details.progress > 0;
            if (swiping != _swiping) setState(() => _swiping = swiping);
          },
          confirmDismiss: (_) async {
            await widget.onDelete();
            return false;
          },
          child: widget.child,
        ),
      ],
    );
  }
}
