import 'package:expense_tracker_app/core/errors/error_message.dart';
import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:expense_tracker_app/core/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final es = lookupAppLocalizations(const Locale('es'));

  for (final error in <Object>[
    StateError('Closed.'),
    ArgumentError('Name is required.'),
    const FormatException('Not a number.'),
    Exception('SqliteException(787): FOREIGN KEY'),
  ]) {
    test('Hides the details of ${error.runtimeType}', () {
      expect(errorMessage(en, error), 'Please try again.');
      expect(errorMessage(es, error), 'Inténtalo de nuevo.');
    });
  }

  test('Every problem is worded in both languages', () {
    for (final problem in Problem.values) {
      final error = ProblemError(problem);
      expect(
        errorMessage(en, error),
        isNot(errorMessage(es, error)),
        reason: problem.name,
      );
    }
  });

  test('Values are worded into the message', () {
    const row = CsvRowError(3, CsvValueError(CsvField.time, '9'), more: 2);
    expect(
      errorMessage(en, row),
      'Row 3: The time "9" cannot be read. Use HH:MM. '
      '2 more rows have problems.',
    );
    expect(
      errorMessage(es, row),
      'Fila 3: No se puede leer la hora "9". Usa HH:MM. '
      '2 filas más tienen problemas.',
    );
    expect(
      errorMessage(es, const CsvColumnsError([0, 4])),
      'Al archivo le faltan estas columnas: Fecha, Monto.',
    );
    expect(
      errorMessage(
        es,
        const ScheduleErrors([
          (name: 'Renta', error: ProblemError(Problem.categoryInactive)),
        ]),
      ),
      'Renta: La categoría seleccionada ya no está activa.',
    );
  });
}
