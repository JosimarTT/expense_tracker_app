/// Text for [error] that is safe to show to the user. The app writes the
/// messages of these error types itself; anything else is a technical detail.
String errorMessage(Object error) {
  final message = switch (error) {
    StateError(:final message) => message,
    ArgumentError(:final message) => message,
    FormatException(:final message) => message,
    _ => null,
  };
  return message is String && message.isNotEmpty
      ? message
      : 'Please try again.';
}
