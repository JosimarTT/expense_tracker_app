import 'package:material_ui/material_ui.dart';

import 'selected_row_fill.dart';

class DropdownOption<T> {
  const DropdownOption({
    required this.value,
    required this.label,
    this.leading,
    this.tooltip,
    this.fieldLabel,
  });

  final T value;
  final String label;

  /// Replaces [label] in the closed field, where there is less room.
  final String? fieldLabel;

  /// Shown before the label in the menu and, while selected, in the field.
  final Widget? leading;

  /// Shown over the closed field while this option is selected.
  final String? tooltip;
}

/// Dropdown for a short list. Its menu opens below the field and marks the
/// selected row like the currency picker does.
class AppDropdown<T> extends StatefulWidget {
  const AppDropdown({
    required this.value,
    required this.options,
    required this.decoration,
    required this.onChanged,
    this.style,
    super.key,
  });

  /// Short enough not to feel like waiting.
  static const openDuration = Duration(milliseconds: 100);

  final T? value;
  final List<DropdownOption<T>> options;
  final InputDecoration decoration;

  /// Null disables the field.
  final ValueChanged<T?>? onChanged;

  /// Defaults to `bodyLarge`, like the other entered values.
  final TextStyle? style;

  @override
  State<AppDropdown<T>> createState() => _AppDropdownState<T>();
}

class _AppDropdownState<T> extends State<AppDropdown<T>> {
  final _focus = FocusNode();
  bool _focused = false;
  RelativeRect _position = RelativeRect.fill;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  TextStyle get _style =>
      widget.style ?? Theme.of(context).textTheme.bodyLarge!;

  /// Just below the field. Keeps the last place if the field is gone.
  RelativeRect _below(NavigatorState navigator) {
    if (!mounted) return _position;
    final field = context.findRenderObject()! as RenderBox;
    final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final corner = field.localToGlobal(
      field.size.bottomLeft(Offset.zero),
      ancestor: overlay,
    );
    return _position = RelativeRect.fromLTRB(
      corner.dx,
      corner.dy,
      overlay.size.width - corner.dx - field.size.width,
      0,
    );
  }

  /// [context] is below the theme that colors the selected row.
  Future<void> _open(BuildContext context) async {
    // Closes the keyboard, and keeps it closed after a choice.
    _focus.requestFocus();
    final colors = Theme.of(context).colorScheme;
    final navigator = Navigator.of(context);
    final width = (context.findRenderObject()! as RenderBox).size.width;
    final style = _style;
    final choice = await showMenu<T>(
      context: context,
      positionBuilder: (_, _) => _below(navigator),
      constraints: BoxConstraints(minWidth: width, maxWidth: width),
      initialValue: widget.value,
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      // The first and last rows reach the menu's edges.
      menuPadding: EdgeInsets.zero,
      popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(duration: AppDropdown.openDuration),
      items: [
        for (final option in widget.options)
          PopupMenuItem(
            value: option.value,
            labelTextStyle: WidgetStatePropertyAll(style),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _menuRow(option, colors),
          ),
      ],
    );
    if (mounted && choice != null) widget.onChanged?.call(choice);
  }

  Widget _menuRow(DropdownOption<T> option, ColorScheme colors) {
    final selected = option.value == widget.value;
    final color = selected ? colors.onPrimaryContainer : null;
    return Semantics(
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            if (option.leading != null) ...[
              option.leading!,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(option.label, style: TextStyle(color: color)),
            ),
            if (selected) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle, color: color),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.onChanged != null;
    final selected = widget.options
        .where((option) => option.value == widget.value)
        .firstOrNull;
    final leading = selected?.leading;
    Widget label = Text(
      // Empty text keeps the height of a field with a value.
      selected?.fieldLabel ?? selected?.label ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _style.copyWith(color: enabled ? null : theme.disabledColor),
    );
    if (selected?.tooltip case final tooltip?) {
      label = Tooltip(message: tooltip, child: label);
    }
    final field = InputDecorator(
      isEmpty: selected == null,
      // The input fill covers the InkWell's own focus highlight.
      isFocused: _focused,
      decoration: widget.decoration.copyWith(
        enabled: enabled,
        prefixIcon: leading == null
            ? null
            : Padding(padding: const EdgeInsets.all(8), child: leading),
        suffixIcon: const Icon(Icons.arrow_drop_down),
      ),
      child: label,
    );
    // showMenu paints the selected menu row with the theme's highlight color.
    return Theme(
      data: theme.copyWith(
        highlightColor: selectedRowFill(
          theme.colorScheme,
          theme.colorScheme.surface,
        ),
      ),
      child: Builder(
        builder: (context) => Semantics(
          button: true,
          enabled: enabled,
          child: InkWell(
            focusNode: _focus,
            onTap: enabled ? () => _open(context) : null,
            onFocusChange: (focused) => setState(() => _focused = focused),
            borderRadius: BorderRadius.circular(20),
            child: field,
          ),
        ),
      ),
    );
  }
}
