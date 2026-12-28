import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A tooltip by its message, including one excluded from semantics, which
/// `find.byTooltip` misses for `material_ui` tooltips.
Finder findTooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
);
