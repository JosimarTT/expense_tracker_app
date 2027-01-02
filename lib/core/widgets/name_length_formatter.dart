import 'package:flutter/services.dart';

/// Stops profile, category and schedule names at 30 characters as they are
/// typed or pasted.
final nameLengthFormatter = LengthLimitingTextInputFormatter(30);
