import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, String> messages(String language) {
    final file = jsonDecode(
      File('lib/core/l10n/app_$language.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    return {
      for (final MapEntry(:key, :value) in file.entries)
        if (!key.startsWith('@')) key: value as String,
    };
  }

  test('Spanish has every English message with the same placeholders', () {
    final en = messages('en');
    final es = messages('es');
    expect(es.keys.toSet(), en.keys.toSet());

    /// The names a message takes, without the words of its plural cases.
    Set<String> names(String message) => {
      for (final match in RegExp(
        r'\{(\w+)(?=\}|, (?:plural|select),)',
      ).allMatches(message))
        match[1]!,
    };
    final file = jsonDecode(
      File('lib/core/l10n/app_en.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final key in en.keys) {
      final declared =
          (file['@$key'] as Map?)?['placeholders'] as Map<String, dynamic>?;
      for (final name in declared?.keys ?? const <String>[]) {
        expect(names(en[key]!), contains(name), reason: 'en $key');
        expect(names(es[key]!), contains(name), reason: 'es $key');
      }
      expect(es[key], isNotEmpty, reason: key);
    }
  });
}
