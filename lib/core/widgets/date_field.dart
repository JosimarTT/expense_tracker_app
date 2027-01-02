import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

/// A date that looks and behaves like the other form inputs.
///
/// Tapping anywhere on it calls [onTap], which should open a date picker.
class DateField extends StatefulWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
    super.key,
  });

  final String label;
  final DateTime? value;

  /// Null disables the field.
  final VoidCallback? onTap;

  /// Adds a clear button while the field is enabled and has a value.
  final VoidCallback? onClear;

  @override
  State<DateField> createState() => _DateFieldState();
}

class _DateFieldState extends State<DateField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = widget.value;
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: widget.onTap,
        onFocusChange: (focused) => setState(() => _focused = focused),
        borderRadius: BorderRadius.circular(20),
        child: InputDecorator(
          isEmpty: value == null,
          // The input fill covers the InkWell's own focus highlight.
          isFocused: _focused,
          decoration: InputDecoration(
            labelText: widget.label,
            enabled: enabled,
            suffixIcon: enabled && value != null && widget.onClear != null
                ? IconButton(
                    tooltip: context.l10n.clearDate,
                    icon: const Icon(Icons.close),
                    onPressed: widget.onClear,
                  )
                : const Icon(Icons.calendar_today_outlined),
          ),
          // Empty text keeps the height of a field with a date.
          child: Text(
            value == null ? '' : DateFormat.yMMMd().format(value),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: enabled ? null : theme.disabledColor,
            ),
          ),
        ),
      ),
    );
  }
}
