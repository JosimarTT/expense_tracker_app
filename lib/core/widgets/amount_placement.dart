import 'package:material_ui/material_ui.dart';

/// Whether a row has room for its amount beside the text rather than below it.
bool fitsAmountBeside(BuildContext context, String amountText) =>
    MediaQuery.sizeOf(context).width >= 390 &&
    MediaQuery.textScalerOf(context).scale(16) <= 20 &&
    amountText.length <= 16;
