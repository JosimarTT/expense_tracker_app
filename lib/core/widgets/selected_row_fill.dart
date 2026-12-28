import 'package:material_ui/material_ui.dart';

/// Fill of the selected row in a picker or dropdown menu, over [rowColor].
Color selectedRowFill(ColorScheme colors, Color rowColor) =>
    // Dark primaryContainer matches unselected rows, so dark mode tints them.
    colors.brightness == Brightness.dark
    ? Color.alphaBlend(colors.primary.withValues(alpha: 0.2), rowColor)
    : colors.primaryContainer;
