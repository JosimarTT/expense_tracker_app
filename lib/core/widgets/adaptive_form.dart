import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Opens a form as a bottom sheet on narrow screens and as a dialog otherwise.
/// Only the form's own actions or system back close it, so input is not lost.
Future<T?> showAdaptiveForm<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final barrier = Theme.of(context).colorScheme.onSurface
      .withValues(alpha: 0.25);
  if (MediaQuery.sizeOf(context).width < 600) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      barrierColor: barrier,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: builder(context),
      ),
    );
  }
  return showDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: barrier,
    builder: builder,
  );
}

/// Whether [context] is inside a form that [showAdaptiveForm] opened as a sheet.
bool isInBottomSheet(BuildContext context) =>
    ModalRoute.of(context) is ModalBottomSheetRoute;

/// The height a form may use above the keyboard and inside the safe areas.
double adaptiveFormMaxHeight(BuildContext context) {
  final media = MediaQuery.of(context);
  return (media.size.height -
          media.viewInsets.bottom -
          media.padding.vertical) *
      0.9;
}

/// Shared layout for forms opened with [showAdaptiveForm].
class AdaptiveForm extends StatelessWidget {
  const AdaptiveForm({
    required this.title,
    required this.content,
    required this.actions,
    required this.saving,
    this.dialogWidth,
    this.fill,
    this.fullHeight = false,
    super.key,
  });

  final String title;

  /// Scrolled by this widget.
  final Widget content;

  /// Shown under [content] at the height left over, and at least
  /// [minFillHeight]. It scrolls itself.
  final Widget? fill;
  static const minFillHeight = 112.0;
  final List<Widget> actions;

  /// Gives a sheet all the height it may use, so that a form whose fields come
  /// and go does not change size.
  final bool fullHeight;

  /// Blocks system back while true.
  final bool saving;
  final double? dialogWidth;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: isInBottomSheet(context)
        ? _sheet(context)
        : AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: dialogWidth,
              child: _FormScrollView(fill: fill, child: content),
            ),
            actions: actions,
          ),
  );

  Widget _sheet(BuildContext context) {
    final maxHeight = adaptiveFormMaxHeight(context);
    // Pinned actions would leave no room for the fields on short screens.
    final pinActions =
        maxHeight >= MediaQuery.textScalerOf(context).scale(16) * 20;
    final actionBar = Padding(
      padding: const EdgeInsets.only(top: 16),
      child: OverflowBar(
        alignment: MainAxisAlignment.end,
        overflowAlignment: OverflowBarAlignment.end,
        spacing: 8,
        children: actions,
      ),
    );
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: fullHeight ? maxHeight : 0,
          maxHeight: maxHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                fit: fullHeight ? FlexFit.tight : FlexFit.loose,
                child: _FormScrollView(
                  fill: fill,
                  footer: pinActions ? null : actionBar,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      content,
                    ],
                  ),
                ),
              ),
              if (pinActions) actionBar,
            ],
          ),
        ),
      ),
    );
  }
}

/// Scrolls the fields, and lets a selection badge at the edge of a field extend
/// into the side padding instead of being cut off.
class _FormScrollView extends StatelessWidget {
  const _FormScrollView({required this.child, this.fill, this.footer});

  final Widget child;
  final Widget? fill;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: const _SideOverflowClipper(),
    child: fill == null
        // Always a column, so the fields keep their state when the footer
        // comes and goes with the keyboard.
        ? SingleChildScrollView(
            clipBehavior: Clip.none,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [child, ?footer],
            ),
          )
        : CustomScrollView(
            clipBehavior: Clip.none,
            slivers: [
              SliverToBoxAdapter(child: child),
              SliverLayoutBuilder(
                builder: (context, constraints) => SliverToBoxAdapter(
                  child: SizedBox(
                    height: max(
                      AdaptiveForm.minFillHeight,
                      constraints.viewportMainAxisExtent -
                          constraints.precedingScrollExtent,
                    ),
                    child: fill,
                  ),
                ),
              ),
              if (footer != null) SliverToBoxAdapter(child: footer),
            ],
          ),
  );
}

class _SideOverflowClipper extends CustomClipper<Rect> {
  const _SideOverflowClipper();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-8, 0, size.width + 8, size.height);

  @override
  bool shouldReclip(_SideOverflowClipper oldClipper) => false;
}
