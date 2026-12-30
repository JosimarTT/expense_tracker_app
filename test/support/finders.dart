import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A tooltip by its message, including one excluded from semantics, which
/// `find.byTooltip` misses for `material_ui` tooltips.
Finder findTooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
);

/// The Stats summary row that shows [label] with [amount].
Finder findSummaryRow(String label, String amount) => find.descendant(
  of: find.byKey(const Key('monthly-summary')),
  matching: find.ancestor(
    of: find.text(amount),
    matching: find.ancestor(of: find.text(label), matching: find.byType(Wrap)),
  ),
);
