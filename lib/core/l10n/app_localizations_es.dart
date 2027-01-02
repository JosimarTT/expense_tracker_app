// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get language => 'Idioma';

  @override
  String get phoneLanguage => 'Idioma del teléfono';

  @override
  String get problemProfileInactive =>
      'El perfil seleccionado ya no está activo.';

  @override
  String get problemProfileMissing => 'El perfil seleccionado ya no existe.';

  @override
  String get problemCategoryInactive =>
      'La categoría seleccionada ya no está activa.';

  @override
  String get problemCategoryMissing => 'No se encontró la categoría.';

  @override
  String get problemCategoryTypeLocked =>
      'Una categoría con historial no puede cambiar de tipo. Archívala y crea una categoría nueva.';

  @override
  String get problemCategoryInUse =>
      'Esta categoría tiene movimientos o programaciones sin terminar. Mejor archívala.';

  @override
  String get problemUnusedMoneyManaged =>
      'El dinero sin usar lo gestiona el ahorro automático y no se puede cambiar.';

  @override
  String get problemUnusedMoneyRecalculated =>
      'El ahorro de dinero sin usar se recalcula automáticamente. Edita los movimientos de origen.';

  @override
  String get problemUnusedMoneyOutOfRange =>
      'El dinero sin usar supera el monto máximo admitido.';

  @override
  String get problemTransactionMissing =>
      'No se encontró el movimiento en el perfil seleccionado.';

  @override
  String get problemAmountNotPositive => 'Ingresa un monto mayor que cero.';

  @override
  String get problemAmountTooLarge => 'El monto es demasiado grande.';

  @override
  String get problemTotalsOutOfRange =>
      'Los totales del mes superan el máximo admitido.';

  @override
  String get problemBudgetExists =>
      'Este perfil ya tiene un presupuesto para este mes.';

  @override
  String get problemBudgetMissing =>
      'No se encontró el presupuesto en el perfil seleccionado.';

  @override
  String get problemPercentRange =>
      'Cada porcentaje debe estar entre 0% y 100%.';

  @override
  String get problemPercentWhole =>
      'Cada porcentaje debe ser un número entero.';

  @override
  String get problemPercentTotal =>
      'Los porcentajes deben sumar exactamente 100%.';

  @override
  String get problemChooseCategory => 'Elige una categoría activa.';

  @override
  String get problemScheduleMissing => 'La programación ya no existe.';

  @override
  String get problemScheduleUnusedMoney =>
      'El dinero sin usar está reservado para el ahorro automático de fin de mes.';

  @override
  String get problemScheduleNeedsCategory =>
      'Elige un perfil activo y una categoría activa que corresponda.';

  @override
  String get problemScheduleCanceled =>
      'Una programación cancelada no se puede restaurar.';

  @override
  String get problemScheduleDatesFixed =>
      'Crea una programación nueva para cambiar la primera fecha o la repetición.';

  @override
  String get problemScheduleAmountInterval =>
      'Ingresa un monto positivo y un intervalo de 1 a 999.';

  @override
  String get problemScheduleEndBeforeStart =>
      'La fecha final no puede ser anterior a la primera fecha.';

  @override
  String get problemScheduleDateRange =>
      'Las fechas deben estar entre 1900 y 2200.';

  @override
  String get problemOccurrenceNotDue =>
      'Este movimiento aún no vence o la programación está en pausa.';

  @override
  String get problemOccurrenceProcessed =>
      'Este movimiento ya se procesó. Actualiza e inténtalo de nuevo.';

  @override
  String get problemFileTooLarge => 'Este archivo es demasiado grande.';

  @override
  String get problemNotABackup =>
      'Este archivo no es una copia de seguridad de Llamita.';

  @override
  String get problemDamagedBackup =>
      'Esta copia de seguridad está dañada o incompleta.';

  @override
  String get problemIncompatibleBackup =>
      'Esta copia se hizo con una versión incompatible de la aplicación.';

  @override
  String get problemBackupNotWritten =>
      'No se pudo escribir la copia de seguridad. Tus datos no cambiaron.';

  @override
  String get problemNotUtf8 =>
      'Este archivo no es texto UTF-8. Guárdalo como \"CSV UTF-8\" e inténtalo de nuevo.';

  @override
  String get problemCsvRepeatedId => 'Una fila anterior ya usa este ID.';

  @override
  String get problemCsvType => 'El tipo debe ser Ingreso, Gasto o Ahorro.';

  @override
  String get problemCsvEmptyCategory => 'La categoría está vacía.';

  @override
  String get problemCsvPaidValue => '\"Pagado con ahorros\" debe ser Sí o No.';

  @override
  String get problemCsvPaidNotExpense =>
      'Solo un gasto se puede pagar con ahorros.';

  @override
  String get tryAgain => 'Inténtalo de nuevo.';

  @override
  String decimalPlaces(int scale) {
    return 'Usa un número positivo con $scale decimales como máximo.';
  }

  @override
  String csvMissingColumns(String columns) {
    return 'Al archivo le faltan estas columnas: $columns.';
  }

  @override
  String csvRow(int row, String problem) {
    return 'Fila $row: $problem';
  }

  @override
  String csvMoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas más tienen problemas.',
      one: '1 fila más tiene problemas.',
    );
    return '$_temp0';
  }

  @override
  String get csvQuoteMisplaced => 'Hay una comilla fuera de lugar.';

  @override
  String get csvQuoteUnclosed => 'Hay una comilla sin cerrar.';

  @override
  String csvBadDate(String text) {
    return 'No se puede leer la fecha \"$text\". Usa AAAA-MM-DD.';
  }

  @override
  String csvBadTime(String text) {
    return 'No se puede leer la hora \"$text\". Usa HH:MM.';
  }

  @override
  String csvBadCurrency(String code) {
    return 'La moneda debe ser $code.';
  }

  @override
  String csvBadAmount(String text, int scale) {
    return 'No se puede leer el monto \"$text\". Usa un número mayor que cero, sin separador de miles y con $scale decimales como máximo.';
  }

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get save => 'Guardar';

  @override
  String get saving => 'Guardando...';

  @override
  String get retry => 'Reintentar';

  @override
  String get clearDate => 'Borrar fecha';

  @override
  String get typeIncome => 'Ingreso';

  @override
  String get typeExpense => 'Gasto';

  @override
  String get typeSavings => 'Ahorro';

  @override
  String saveTransactionFailed(String reason) {
    return 'No se pudo guardar el movimiento: $reason';
  }

  @override
  String overLimit(String category, String amount) {
    return '$category supera su límite mensual por $amount.';
  }

  @override
  String get paidFromSavings => 'Pagado con ahorros';

  @override
  String savingsLeft(String amount) {
    return 'Ahorro disponible: $amount';
  }

  @override
  String get addTransaction => 'Agregar movimiento';

  @override
  String get editTransaction => 'Editar movimiento';

  @override
  String amountIn(String code) {
    return 'Monto ($code)';
  }

  @override
  String get category => 'Categoría';

  @override
  String get date => 'Fecha';

  @override
  String get notesOptional => 'Notas (opcional)';

  @override
  String get transactionNotesHint => 'Agrega detalles del movimiento';

  @override
  String get duplicate => 'Duplicar';

  @override
  String importNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuevos.',
      one: '1 nuevo.',
    );
    return '$_temp0';
  }

  @override
  String importKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Los $count que ya están en este dispositivo se quedan igual.',
      one: 'El que ya está en este dispositivo se queda igual.',
    );
    return '$_temp0';
  }

  @override
  String importMatch(int added, int changed, int deleted) {
    return 'Igualar al archivo: $added agregados, $changed modificados, $deleted eliminados. Los presupuestos y las programaciones se quedan.';
  }

  @override
  String importNewCategories(String names) {
    return 'Categorías nuevas: $names. Las categorías de gasto nuevas cuentan como Deseos.';
  }

  @override
  String importWithoutId(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count filas sin ID se agregarán como nuevas, cada vez que uses Agregar.',
      one: '1 fila sin ID se agregará como nueva, cada vez que uses Agregar.',
    );
    return '$_temp0';
  }

  @override
  String importUnusedMoney(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count filas de \"Dinero sin usar\" omitidas: la aplicación las calcula.',
      one: '1 fila de \"Dinero sin usar\" omitida: la aplicación las calcula.',
    );
    return '$_temp0';
  }

  @override
  String get importTitle => 'Importar movimientos';

  @override
  String importSummary(int count, String profile) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count movimientos para \"$profile\".',
      one: '1 movimiento para \"$profile\".',
    );
    return '$_temp0';
  }

  @override
  String get dateOrder => 'Orden de la fecha';

  @override
  String dayFirstExample(String text, String date) {
    return 'Día primero: $text es $date';
  }

  @override
  String get dayFirst => 'Día primero';

  @override
  String monthFirstExample(String text, String date) {
    return 'Mes primero: $text es $date';
  }

  @override
  String get monthFirst => 'Mes primero';

  @override
  String dateReadAs(String text, String date) {
    return '$text se lee como $date.';
  }

  @override
  String get importAdd => 'Agregar';

  @override
  String get replace => 'Reemplazar';

  @override
  String get importAction => 'Importar';

  @override
  String get replaceOnDeviceTitle => '¿Reemplazar en este dispositivo?';

  @override
  String replaceOnDeviceMessage(String names) {
    return 'Se reemplazará con la copia de seguridad: $names. No se puede deshacer.';
  }

  @override
  String get backupRestored => 'Copia de seguridad restaurada.';

  @override
  String backupRestoredWithout(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copia restaurada sin $names, que están dañados.',
      one: 'Copia restaurada sin $names, que está dañado.',
    );
    return '$_temp0';
  }

  @override
  String restoreBackupFailed(String reason) {
    return 'No se pudo restaurar la copia de seguridad: $reason';
  }

  @override
  String backUpFailed(String reason) {
    return 'No se pudo guardar la copia de seguridad: $reason';
  }

  @override
  String exportFailed(String reason) {
    return 'No se pudieron exportar los movimientos: $reason';
  }

  @override
  String importFailed(String reason) {
    return 'No se pudieron importar los movimientos: $reason';
  }

  @override
  String automaticSavingsFailed(String reason) {
    return 'No se pudo actualizar el ahorro automático: $reason';
  }

  @override
  String deleteProfileFailed(String reason) {
    return 'No se pudo eliminar el perfil: $reason';
  }

  @override
  String appearanceFailed(String reason) {
    return 'No se pudo cambiar la apariencia: $reason';
  }

  @override
  String languageFailed(String reason) {
    return 'No se pudo cambiar el idioma: $reason';
  }

  @override
  String get backupSaved => 'Copia de seguridad guardada.';

  @override
  String get nothingToExport => 'No hay movimientos para exportar.';

  @override
  String exported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count movimientos exportados.',
      one: '1 movimiento exportado.',
    );
    return '$_temp0';
  }

  @override
  String get replaceTransactionsTitle => '¿Reemplazar movimientos?';

  @override
  String replaceTransactionsMessage(
    String profile,
    int added,
    int changed,
    int deleted,
  ) {
    return 'Para igualar al archivo, en \"$profile\" habrá $added agregados, $changed modificados y $deleted eliminados. No se puede deshacer.';
  }

  @override
  String importedAdded(int added) {
    return 'Importación: $added agregados.';
  }

  @override
  String importedAll(int added, int changed, int deleted) {
    return 'Importación: $added agregados, $changed modificados, $deleted eliminados.';
  }

  @override
  String get sectionBackup => 'Copia de seguridad';

  @override
  String get backUpData => 'Guardar copia de seguridad';

  @override
  String get savingEllipsis => 'Guardando…';

  @override
  String get backUpHint =>
      'Guarda todo en un archivo. El archivo no está cifrado.';

  @override
  String get restoreBackup => 'Restaurar copia';

  @override
  String get restoring => 'Restaurando…';

  @override
  String get restoreHint => 'Recupera tus datos desde un archivo de copia.';

  @override
  String get sectionSpreadsheet => 'Hoja de cálculo';

  @override
  String get exportTransactions => 'Exportar movimientos';

  @override
  String get exporting => 'Exportando…';

  @override
  String exportHint(String profile) {
    return 'Abre los movimientos de \"$profile\" en una hoja de cálculo.';
  }

  @override
  String get importing => 'Importando…';

  @override
  String importHint(String profile) {
    return 'Agrega o reemplaza movimientos de \"$profile\" desde un archivo CSV.';
  }

  @override
  String get damagedProfile => 'Dañado, no se puede restaurar';

  @override
  String replacesOnDevice(int count, String name, int device) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Reemplaza \"$name\" en este dispositivo\nDispositivo: $device · Copia: $count movimientos',
      one:
          'Reemplaza \"$name\" en este dispositivo\nDispositivo: $device · Copia: 1 movimiento',
    );
    return '$_temp0';
  }

  @override
  String addsProfile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Agrega un perfil nuevo · $count movimientos',
      one: 'Agrega un perfil nuevo · 1 movimiento',
    );
    return '$_temp0';
  }

  @override
  String addsProfileSameName(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Agrega un perfil nuevo con el mismo nombre · $count movimientos',
      one: 'Agrega un perfil nuevo con el mismo nombre · 1 movimiento',
    );
    return '$_temp0';
  }

  @override
  String backupOf(String date) {
    return 'Copia del $date. Los perfiles sin marcar se quedan como están.';
  }

  @override
  String get restore => 'Restaurar';

  @override
  String get paletteSky => 'Cielo';

  @override
  String get paletteHoney => 'Miel';

  @override
  String get paletteSage => 'Salvia';

  @override
  String get darkMode => 'Modo oscuro';

  @override
  String get colorPalette => 'Paleta de colores';

  @override
  String get sectionProfile => 'Perfil';

  @override
  String get editProfile => 'Editar perfil';

  @override
  String get createProfile => 'Crear perfil';

  @override
  String get autoSaveTitle => 'Ahorrar automáticamente el dinero sin usar';

  @override
  String get autoSaveHint =>
      'A partir de este mes, registra como ahorro el dinero que sobre al terminar cada mes, con la aplicación abierta o la próxima vez que la abras. No se mueve dinero entre cuentas.';

  @override
  String get sectionManage => 'Administrar';

  @override
  String get manageCategories => 'Administrar categorías';

  @override
  String get scheduledTransactions => 'Movimientos programados';

  @override
  String get sectionApp => 'Aplicación';

  @override
  String get deleteProfile => 'Eliminar perfil';

  @override
  String profileDeleted(String name) {
    return 'El perfil \"$name\" se eliminó de forma permanente.';
  }

  @override
  String get tabHome => 'Inicio';

  @override
  String get tabTransactions => 'Movimientos';

  @override
  String get tabStats => 'Análisis';

  @override
  String get tabSettings => 'Ajustes';

  @override
  String get backToMonths => 'Volver a la vista mensual';

  @override
  String get previousMonth => 'Mes anterior';

  @override
  String get previousYear => 'Año anterior';

  @override
  String get nextMonth => 'Mes siguiente';

  @override
  String get nextYear => 'Año siguiente';

  @override
  String get searchHint => 'Categoría, notas o monto';

  @override
  String get closeSearch => 'Cerrar búsqueda';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get searchStats => 'Buscar en el análisis';

  @override
  String get searchTransactions => 'Buscar movimientos';

  @override
  String get filterStats => 'Filtrar el análisis';

  @override
  String get filterTransactions => 'Filtrar y ordenar movimientos';

  @override
  String rememberProfileFailed(String reason) {
    return 'No se pudo recordar el perfil seleccionado: $reason';
  }

  @override
  String restoreTransactionFailed(String reason) {
    return 'No se pudo restaurar el movimiento: $reason';
  }

  @override
  String deleteTransactionFailed(String reason) {
    return 'No se pudo eliminar el movimiento: $reason';
  }

  @override
  String deleteBudgetFailed(String reason) {
    return 'No se pudo eliminar el presupuesto: $reason';
  }

  @override
  String get profilesLoadFailed =>
      'No se pudieron cargar los perfiles. Tus datos no se han borrado.';

  @override
  String get transactionDeleted => 'Movimiento eliminado.';

  @override
  String get undo => 'Deshacer';

  @override
  String get deleteBudgetTitle => '¿Eliminar presupuesto?';

  @override
  String deleteBudgetMessage(String month) {
    return '¿Eliminar el presupuesto definido en $month? Los meses que lo usan vuelven al presupuesto anterior o se quedan sin ninguno. Tus movimientos se conservan.';
  }

  @override
  String get profileLoadFailed =>
      'No se pudo cargar este perfil. Inténtalo de nuevo.';

  @override
  String get totalsExceeded =>
      'Los totales del mes superan el máximo admitido. Edita o elimina un movimiento para calcularlos.';

  @override
  String get transactionsLoadFailed =>
      'No se pudieron cargar los movimientos. Inténtalo de nuevo.';

  @override
  String get noFilterMatches => 'Ningún movimiento coincide con los filtros.';

  @override
  String get notFiltered => 'Los filtros no lo afectan';

  @override
  String get needs => 'Necesidades';

  @override
  String get wants => 'Deseos';

  @override
  String removeFilter(String label) {
    return 'Quitar el filtro $label';
  }

  @override
  String get clear => 'Limpiar';

  @override
  String get clearFilters => 'Limpiar filtros';

  @override
  String archivedName(String name) {
    return '$name (archivada)';
  }

  @override
  String get categoryLimits => 'Límites por categoría';

  @override
  String amountOver(String amount) {
    return '$amount de más';
  }

  @override
  String amountLeft(String amount) {
    return 'Quedan $amount';
  }

  @override
  String amountOf(String amount, String total) {
    return '$amount de $total';
  }

  @override
  String spendingOf(String name) {
    return 'Gasto en $name';
  }

  @override
  String emptyMonth(String month) {
    return '¡No hay movimientos en $month!';
  }

  @override
  String get emptyHint =>
      'Un nuevo comienzo para tu dinero. Registra tu primer café, tus compras o tu sueldo para empezar.';

  @override
  String get addFirstTransaction => 'Agregar el primer movimiento';

  @override
  String get expenses => 'Gastos';

  @override
  String get incomeLabel => 'Ingresos';

  @override
  String get savingsLabel => 'Ahorros';

  @override
  String fromIncomeAndSavings(String income, String savings) {
    return 'De ingresos $income · De ahorros $savings';
  }

  @override
  String savedLeft(String amount) {
    return 'Quedan $amount';
  }

  @override
  String percentOfIncome(String percent) {
    return '$percent% del ingreso';
  }

  @override
  String get recentTransactions => 'Movimientos recientes';

  @override
  String get viewAll => 'Ver todo';

  @override
  String get today => 'Hoy';

  @override
  String get yesterday => 'Ayer';

  @override
  String daysAgo(int days) {
    return 'Hace $days días';
  }

  @override
  String get all => 'Todo';

  @override
  String get goalsLoadFailed =>
      'No se pudieron cargar las metas de ahorro. Reintentar';

  @override
  String get savingsGoals => 'Metas de ahorro';

  @override
  String get manage => 'Administrar';

  @override
  String get manageGoals => 'Administrar las metas de ahorro';

  @override
  String get allTime => 'Desde siempre.';

  @override
  String toGo(String amount) {
    return 'Faltan $amount';
  }

  @override
  String get reached => 'Lograda';

  @override
  String extra(String amount) {
    return '$amount extra';
  }

  @override
  String targetPassed(String date) {
    return 'La fecha objetivo, $date, ya pasó.';
  }

  @override
  String saveBy(String amount, String date) {
    return 'Ahorra $amount antes del $date.';
  }

  @override
  String saveMonthlyBy(String amount, String date) {
    return 'Ahorra $amount al mes para lograrlo antes del $date.';
  }

  @override
  String savingsGoalOf(String name) {
    return 'Meta de ahorro $name';
  }

  @override
  String get monthlyBudget => 'Presupuesto mensual';

  @override
  String get editBudget => 'Editar presupuesto mensual';

  @override
  String get deleteBudget => 'Eliminar presupuesto';

  @override
  String get noBudget =>
      'No hay presupuesto para este mes. Define uno para ver tu avance. Los meses siguientes lo usan hasta que lo cambies.';

  @override
  String get setBudget => 'Definir presupuesto mensual';

  @override
  String get customBuckets =>
      'Esta regla tiene grupos personalizados. El editor actual solo admite Necesidades, Deseos y Ahorros, y no la sobrescribirá.';

  @override
  String get addIncome =>
      'Agrega el ingreso de este mes para ver tus límites. Puedes usar una fecha futura.';

  @override
  String amountSpent(String amount) {
    return '$amount gastado';
  }

  @override
  String get noSavingsTarget => 'Este presupuesto no tiene meta de ahorro';

  @override
  String get recordIncome => 'Registra ingresos para tener una meta';

  @override
  String get zeroTarget => 'La meta de este mes es cero';

  @override
  String savedNoTarget(String amount, String reason) {
    return '$amount ahorrado · $reason';
  }

  @override
  String get savingsProgress => 'Avance del ahorro';

  @override
  String deleteNamed(String name) {
    return 'Eliminar $name';
  }

  @override
  String get swipeHint =>
      'Desliza a la izquierda para eliminar. Toca para editar.';

  @override
  String get dismissHint => 'Cerrar la sugerencia';

  @override
  String get loadMore => 'Cargar más';

  @override
  String get automaticSavingsNote =>
      'Automático; edita los movimientos de origen para recalcularlo';

  @override
  String get spendingOverview => 'Resumen de gastos';

  @override
  String get other => 'Otros';

  @override
  String otherCategories(int count, String names) {
    return 'Otros: $count categorías. $names';
  }

  @override
  String openStats(String description) {
    return '$description. Abre Análisis para ver el detalle completo.';
  }

  @override
  String chartTotal(String amount) {
    return 'Gastos totales: $amount. Sigue el detalle por categoría.';
  }

  @override
  String get noExpensesMonth =>
      'No hay gastos este mes. Aquí aparecerá el detalle por categoría.';

  @override
  String get noExpensesPeriod =>
      'No hay gastos en este periodo. Aquí aparecerá el detalle por categoría.';

  @override
  String get expensesInPeriod => 'Gastos del periodo seleccionado.';

  @override
  String get noPreviousExpenses =>
      'No hay gastos del mes anterior para comparar.';

  @override
  String timesPrevious(String times) {
    return '$times veces el mes anterior.';
  }

  @override
  String get unchanged => 'Igual que el mes anterior.';

  @override
  String spendingUp(String percent) {
    return '$percent% más que el mes anterior.';
  }

  @override
  String spendingDown(String percent) {
    return '$percent% menos que el mes anterior.';
  }

  @override
  String get totalExpenses => 'Gastos totales';

  @override
  String get runningTotal => 'Total acumulado';

  @override
  String trendTitle(String frequency) {
    String _temp0 = intl.Intl.selectLogic(frequency, {
      'day': 'Tendencia diaria',
      'week': 'Tendencia semanal',
      'month': 'Tendencia mensual',
      'other': 'Tendencia anual',
    });
    return '$_temp0';
  }

  @override
  String trendEmpty(String type, String frequency) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'expense': 'un gasto',
      'income': 'un ingreso',
      'savings': 'un ahorro',
      'other': 'un movimiento',
    });
    String _temp1 = intl.Intl.selectLogic(frequency, {
      'day': 'diaria',
      'week': 'semanal',
      'month': 'mensual',
      'other': 'anual',
    });
    return 'Registra $_temp0 para ver tu tendencia $_temp1.';
  }

  @override
  String trendSemantics(String type, String frequency) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'expense': 'Gastos',
      'income': 'Ingresos',
      'savings': 'Ahorros',
      'other': 'Gastos, ingresos y ahorros',
    });
    String _temp1 = intl.Intl.selectLogic(frequency, {
      'day': 'por día',
      'week': 'por semana',
      'month': 'por mes',
      'other': 'por año',
    });
    return '$_temp0 $_temp1';
  }

  @override
  String get statsLoadFailed =>
      'No se pudo cargar el análisis. Inténtalo de nuevo.';

  @override
  String get retryStats => 'Reintentar análisis';

  @override
  String get expensesByCategory => 'Gastos por categoría';

  @override
  String get monthlySummary => 'Resumen mensual';

  @override
  String get periodSummary => 'Resumen del periodo';

  @override
  String get clearFiltersToAllocate =>
      'Quita los filtros de tipo, categoría y búsqueda para ver cuánto queda por asignar.';

  @override
  String get periodTotalsExceeded =>
      'Los totales del periodo superan el máximo admitido. Ajusta los filtros para calcularlos.';

  @override
  String get budgetMonthOnly =>
      'Las metas del presupuesto solo aparecen en la vista mensual.';

  @override
  String get remainingToAllocate => 'Por asignar';

  @override
  String get filterAndSort => 'Filtrar y ordenar';

  @override
  String get reset => 'Restablecer';

  @override
  String get month => 'Mes';

  @override
  String get year => 'Año';

  @override
  String get customRange => 'Rango personalizado';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get newestFirst => 'Más recientes primero';

  @override
  String get oldestFirst => 'Más antiguos primero';

  @override
  String get type => 'Tipo';

  @override
  String get categories => 'Categorías';

  @override
  String get showArchived => 'Mostrar archivadas';

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get categoriesLoadFailed =>
      'No se pudieron cargar las categorías. Inténtalo de nuevo.';

  @override
  String get retryCategories => 'Reintentar categorías';

  @override
  String get noCategoriesForType => 'No hay categorías de este tipo.';

  @override
  String get countFailed =>
      'No se pudieron contar los movimientos. Inténtalo de nuevo.';

  @override
  String get retryCount => 'Reintentar conteo';

  @override
  String get showTransactions => 'Ver movimientos';

  @override
  String showCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count movimientos',
      one: 'Ver 1 movimiento',
    );
    return '$_temp0';
  }

  @override
  String iconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'grocery': 'supermercado',
      'restaurant': 'restaurante',
      'coffee': 'café',
      'fast_food': 'comida rápida',
      'pizza': 'pizza',
      'bakery': 'panadería',
      'fruit': 'fruta',
      'meat': 'carne',
      'ice_cream': 'helado',
      'beer': 'cerveza',
      'wine': 'vino',
      'lunch_box': 'lonchera',
      'home': 'casa',
      'bolt': 'electricidad',
      'water': 'agua',
      'heating': 'calefacción',
      'internet': 'internet',
      'phone': 'teléfono',
      'furniture': 'muebles',
      'bed': 'cama',
      'laundry': 'lavandería',
      'cleaning': 'limpieza',
      'tools': 'herramientas',
      'garden': 'jardín',
      'key': 'llave',
      'trash': 'basura',
      'directions_car': 'auto',
      'bus': 'autobús',
      'train': 'tren',
      'taxi': 'taxi',
      'bicycle': 'bicicleta',
      'motorcycle': 'motocicleta',
      'scooter': 'scooter',
      'fuel': 'combustible',
      'parking': 'estacionamiento',
      'car_repair': 'taller mecánico',
      'shopping_bag': 'bolsa de compras',
      'clothes': 'ropa',
      'shoes': 'zapatos',
      'handbag': 'cartera',
      'jewelry': 'joyas',
      'glasses': 'lentes',
      'headphones': 'audífonos',
      'camera': 'cámara',
      'gift': 'regalo',
      'package': 'paquete',
      'health_and_safety': 'salud',
      'fitness_center': 'gimnasio',
      'medicine': 'medicina',
      'stethoscope': 'estetoscopio',
      'tooth': 'diente',
      'hospital': 'hospital',
      'haircut': 'corte de pelo',
      'cosmetics': 'cosméticos',
      'spa': 'spa',
      'yoga': 'yoga',
      'pets': 'mascotas',
      'pet_food': 'comida para mascotas',
      'baby': 'bebé',
      'toys': 'juguetes',
      'family': 'familia',
      'heart': 'corazón',
      'wedding': 'boda',
      'birthday': 'cumpleaños',
      'charity': 'donaciones',
      'movie': 'películas',
      'subscriptions': 'suscripciones',
      'television': 'televisión',
      'music': 'música',
      'games': 'juegos',
      'books': 'libros',
      'sports': 'deportes',
      'swimming': 'natación',
      'art': 'arte',
      'knitting': 'tejido',
      'ticket': 'entrada',
      'party': 'fiesta',
      'camping': 'campamento',
      'flight': 'vuelo',
      'hotel': 'hotel',
      'beach': 'playa',
      'suitcase': 'maleta',
      'map': 'mapa',
      'passport': 'pasaporte',
      'work': 'trabajo',
      'school': 'escuela',
      'office': 'oficina',
      'computer': 'computadora',
      'pencil': 'lápiz',
      'calculator': 'calculadora',
      'newspaper': 'periódico',
      'category': 'categoría',
      'payments': 'pagos',
      'piggy_bank': 'alcancía',
      'bank': 'banco',
      'credit_card': 'tarjeta de crédito',
      'coins': 'monedas',
      'investments': 'inversiones',
      'tax': 'impuestos',
      'insurance': 'seguro',
      'other': 'icono',
    });
    return '$_temp0';
  }

  @override
  String iconGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'food': 'Comida y bebida',
      'bills': 'Hogar y cuentas',
      'transport': 'Transporte',
      'shopping': 'Compras',
      'health': 'Salud y cuidado',
      'family': 'Familia y mascotas',
      'leisure': 'Ocio',
      'travel': 'Viajes',
      'work': 'Trabajo y estudios',
      'money': 'Dinero y otros',
      'other': 'Otros',
    });
    return '$_temp0';
  }

  @override
  String get problemAmountAboveZeroOrEmpty =>
      'Ingresa un monto mayor que cero o déjalo vacío.';

  @override
  String get archivedNameTaken =>
      'Una categoría archivada tiene este nombre. Restáurala o elige otro nombre.';

  @override
  String get categoryNameTaken => 'Ya existe una categoría con este nombre.';

  @override
  String get enterCategoryName => 'Ingresa un nombre para la categoría.';

  @override
  String get enterGoalOrClear => 'Ingresa una meta o borra la fecha.';

  @override
  String get newCategory => 'Nueva categoría';

  @override
  String get editCategory => 'Editar categoría';

  @override
  String get categoryHistoryNote =>
      'Los cambios de nombre, icono y color también se ven en los movimientos anteriores. Una categoría con historial no puede cambiar de tipo.';

  @override
  String get categoryName => 'Nombre de la categoría';

  @override
  String get transactionType => 'Tipo de movimiento';

  @override
  String get targetDate => 'Fecha objetivo (opcional)';

  @override
  String get budgetClass => 'Clasificación del presupuesto';

  @override
  String get color => 'Color';

  @override
  String get icon => 'Icono';

  @override
  String get saveCategory => 'Guardar categoría';

  @override
  String savingsGoalIn(String code) {
    return 'Meta de ahorro ($code)';
  }

  @override
  String monthlyLimitIn(String code) {
    return 'Límite mensual ($code)';
  }

  @override
  String colorValue(String value) {
    return 'Color $value';
  }

  @override
  String saveCategoryFailed(String reason) {
    return 'No se pudo guardar la categoría: $reason';
  }

  @override
  String checkSchedulesFailed(String reason) {
    return 'No se pudieron revisar las programaciones: $reason';
  }

  @override
  String archiveCategoryFailed(String reason) {
    return 'No se pudo archivar la categoría: $reason';
  }

  @override
  String restoreCategoryFailed(String reason) {
    return 'No se pudo restaurar la categoría: $reason';
  }

  @override
  String deleteCategoryFailed(String reason) {
    return 'No se pudo eliminar la categoría: $reason';
  }

  @override
  String loadCategoriesFailed(String reason) {
    return 'No se pudieron cargar las categorías: $reason';
  }

  @override
  String checkReferencesFailed(String reason) {
    return 'No se pudo revisar el uso de la categoría: $reason';
  }

  @override
  String archiveTitle(String name) {
    return '¿Archivar \"$name\"?';
  }

  @override
  String get archiveMessage =>
      'Ya no aparecerá al agregar movimientos. Los movimientos y los totales del presupuesto no cambian.';

  @override
  String archiveSchedules(String names) {
    return 'La usan estas programaciones: $names. No podrán registrarse hasta que restaures la categoría o les elijas otra.';
  }

  @override
  String get archive => 'Archivar';

  @override
  String get deleteCategoryTitle => '¿Eliminar la categoría para siempre?';

  @override
  String deleteCategoryMessage(String name) {
    return '¿Eliminar \"$name\" de forma permanente? No se puede deshacer.';
  }

  @override
  String deleteCategorySchedules(String names) {
    return 'También se eliminarán sus programaciones terminadas: $names.';
  }

  @override
  String get deleteCategoryRecords =>
      'También se borrarán definitivamente los registros ya eliminados de esta categoría.';

  @override
  String get deletePermanently => 'Eliminar para siempre';

  @override
  String get noCategories => 'Aún no hay categorías.';

  @override
  String get addCategory => 'Agregar categoría';

  @override
  String get archived => 'Archivadas';

  @override
  String editNamed(String name) {
    return 'Editar $name';
  }

  @override
  String archiveNamed(String name) {
    return 'Archivar $name';
  }

  @override
  String restoreNamed(String name) {
    return 'Restaurar $name';
  }

  @override
  String deleteNamedPermanently(String name) {
    return 'Eliminar $name para siempre';
  }

  @override
  String get cannotDeleteCategory =>
      'No se puede eliminar: tiene movimientos o programaciones sin terminar';

  @override
  String currencyName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'ARS': 'Peso argentino',
      'AUD': 'Dólar australiano',
      'BHD': 'Dinar bareiní',
      'BRL': 'Real brasileño',
      'CAD': 'Dólar canadiense',
      'CHF': 'Franco suizo',
      'CLP': 'Peso chileno',
      'CNY': 'Yuan chino',
      'COP': 'Peso colombiano',
      'EUR': 'Euro',
      'GBP': 'Libra esterlina',
      'INR': 'Rupia india',
      'JPY': 'Yen japonés',
      'KRW': 'Won surcoreano',
      'KWD': 'Dinar kuwaití',
      'MXN': 'Peso mexicano',
      'PEN': 'Sol peruano',
      'USD': 'Dólar estadounidense',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get chooseCurrency => 'Elige la moneda';

  @override
  String get chooseCurrencyHint => 'Elige la moneda de este perfil.';

  @override
  String get searchCurrencies => 'Buscar monedas';

  @override
  String get currencySearchHint => 'Nombre, código o país';

  @override
  String get clearCurrencySearch => 'Borrar la búsqueda de monedas';

  @override
  String get popularCurrencies => 'Monedas populares';

  @override
  String get noMatchingCurrencies => 'Ninguna moneda coincide.';

  @override
  String allCurrencies(int count) {
    return 'Todas las monedas ($count)';
  }

  @override
  String matchingCurrencies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count monedas coinciden',
      one: '1 moneda coincide',
    );
    return '$_temp0';
  }

  @override
  String get deleteProfileTitle => '¿Eliminar el perfil para siempre?';

  @override
  String deleteProfileMessage(String name) {
    return 'Se eliminará \"$name\" y se borrarán de este dispositivo todos sus movimientos, programaciones, categorías y presupuestos. No se puede deshacer.';
  }

  @override
  String get deleteWord => 'ELIMINAR';

  @override
  String typeToConfirm(String word) {
    return 'Escribe $word para confirmar.';
  }

  @override
  String get confirmation => 'Confirmación';

  @override
  String get totalOutOfRange => 'El total supera el máximo admitido';

  @override
  String get activeProfile => 'Perfil activo';

  @override
  String avatarNamed(String name) {
    return 'Avatar $name';
  }

  @override
  String get enterProfileName => 'Ingresa un nombre para el perfil.';

  @override
  String get profileNameTaken => 'Ya existe un perfil con este nombre.';

  @override
  String get createLocalProfile => 'Crear perfil local';

  @override
  String get closeProfileEditing => 'Cerrar la edición del perfil';

  @override
  String get closeProfileCreation => 'Cerrar la creación del perfil';

  @override
  String get chooseAvatar => 'ELIGE UN AVATAR';

  @override
  String get profileName => 'NOMBRE DEL PERFIL';

  @override
  String get profileNameHint => 'p. ej. Personal';

  @override
  String get profileNameAvailable => 'El nombre está disponible';

  @override
  String get profileCurrency => 'MONEDA DEL PERFIL';

  @override
  String get currencyFixed => 'La moneda no se puede cambiar después.';

  @override
  String get verifyNamesFailed =>
      'No se pudieron cargar los perfiles para revisar el nombre.';

  @override
  String get create => 'Crear';

  @override
  String example(String amount) {
    return 'Ejemplo: $amount';
  }

  @override
  String verifyNameFailed(String reason) {
    return 'No se pudo revisar el nombre del perfil: $reason';
  }

  @override
  String createProfileFailed(String reason) {
    return 'No se pudo crear el perfil: $reason';
  }

  @override
  String updateProfileFailed(String reason) {
    return 'No se pudo actualizar el perfil: $reason';
  }

  @override
  String starterCategory(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'investments': 'Inversiones',
      'retirement': 'Jubilación',
      'emergency_fund': 'Fondo de emergencia',
      'unused_money': 'Dinero sin usar',
      'salary': 'Sueldo',
      'other_income': 'Otros ingresos',
      'housing': 'Vivienda',
      'groceries': 'Supermercado',
      'transport': 'Transporte',
      'dining': 'Restaurantes',
      'entertainment': 'Entretenimiento',
      'other_expense': 'Otros gastos',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get welcome => '¡Te damos la bienvenida a Llamita!';

  @override
  String get tagline => 'Una forma simple de seguir tus gastos.';

  @override
  String get featureClearTitle => 'Ve tus gastos con claridad';

  @override
  String get featureClearText => 'Ingresos, gastos y presupuestos.';

  @override
  String get featureLocalTitle => 'Guardado en este dispositivo';

  @override
  String get featureLocalText => 'Sin cuenta y sin anuncios.';

  @override
  String get featureProfilesTitle => 'Perfiles separados';

  @override
  String get featureProfilesText => 'Un espacio aparte para cada presupuesto.';

  @override
  String get createFirstProfile => 'Crea tu primer perfil';

  @override
  String get statusDue => 'Vencidos';

  @override
  String get statusUpcoming => 'Próximos';

  @override
  String get statusPaused => 'En pausa';

  @override
  String get statusCompleted => 'Terminados';

  @override
  String get oneTime => 'Una vez';

  @override
  String get resumeScheduleTitle => '¿Reanudar la programación?';

  @override
  String get stayPaused => 'Seguir en pausa';

  @override
  String get skipMissed => 'Omitir los atrasados';

  @override
  String get postMissed => 'Registrar los atrasados';

  @override
  String get keepToConfirm => 'Dejar para confirmar';

  @override
  String get cancelScheduleTitle => '¿Cancelar la programación?';

  @override
  String get cancelScheduleMessage =>
      'No habrá más movimientos. Los ya registrados no cambian.';

  @override
  String get cancelSchedule => 'Cancelar programación';

  @override
  String get keepSchedule => 'Conservar programación';

  @override
  String get processDue => 'Procesar programaciones vencidas';

  @override
  String get categoriesLoadRetry =>
      'No se pudieron cargar las categorías. Reintentar';

  @override
  String get schedulesLoadFailed =>
      'No se pudieron cargar las programaciones. Toca para reintentar.';

  @override
  String get addSchedule => 'Agregar programación';

  @override
  String get plannedNote =>
      'Los movimientos programados cuentan en los totales solo cuando los confirmas. Los automáticos se registran al abrir la aplicación, o a medianoche si está abierta.';

  @override
  String get noSchedules => 'Aún no hay programaciones.';

  @override
  String get confirmOrSkipAll => 'Confirmar u omitir todos';

  @override
  String get automatic => 'Automático';

  @override
  String get categoryArchivedSchedule =>
      'Categoría archivada. Restáurala o edita la programación antes de registrar.';

  @override
  String get confirm => 'Confirmar';

  @override
  String get skipEntry => 'Omitir este';

  @override
  String get edit => 'Editar';

  @override
  String get resume => 'Reanudar';

  @override
  String get pause => 'Pausar';

  @override
  String recurrence(String unit, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count días',
      one: 'Cada día',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count semanas',
      one: 'Cada semana',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count meses',
      one: 'Cada mes',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count años',
      one: 'Cada año',
    );
    String _temp4 = intl.Intl.selectLogic(unit, {
      'day': '$_temp0',
      'week': '$_temp1',
      'month': '$_temp2',
      'other': '$_temp3',
    });
    return '$_temp4';
  }

  @override
  String missedPost(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$name\" tiene $count movimientos atrasados. ¿Los registras ahora o los omites? Los omitidos no se pueden recuperar.',
      one:
          '\"$name\" tiene 1 movimiento atrasado. ¿Lo registras ahora o lo omites? Los omitidos no se pueden recuperar.',
    );
    return '$_temp0';
  }

  @override
  String missedConfirm(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$name\" tiene $count movimientos atrasados. ¿Los dejas para confirmarlos uno por uno o los omites? Los omitidos no se pueden recuperar.',
      one:
          '\"$name\" tiene 1 movimiento atrasado. ¿Lo dejas para confirmarlo o lo omites? Los omitidos no se pueden recuperar.',
    );
    return '$_temp0';
  }

  @override
  String scheduleActionFailed(String reason) {
    return 'No se pudo completar la acción: $reason';
  }

  @override
  String dueOn(String date) {
    return 'Vence $date';
  }

  @override
  String nextOn(String date) {
    return 'Próximo $date';
  }

  @override
  String until(String date) {
    return 'Hasta $date';
  }

  @override
  String confirmNamed(String name) {
    return 'Confirmar $name';
  }

  @override
  String actionsFor(String name) {
    return 'Acciones de $name';
  }

  @override
  String get intervalRange => 'Ingresa un número entero de 1 a 999.';

  @override
  String get hintFewer =>
      'Para registrar menos, vuelve y elige una primera fecha posterior.';

  @override
  String get hintOneByOne =>
      'Para confirmarlos uno por uno, vuelve y desactiva el registro automático.';

  @override
  String get postPastTitle => '¿Registrar los movimientos atrasados?';

  @override
  String get goBack => 'Volver';

  @override
  String get saveAndPost => 'Guardar y registrar';

  @override
  String get newSchedule => 'Nueva programación';

  @override
  String get editSchedule => 'Editar programación';

  @override
  String get scheduleName => 'Nombre de la programación';

  @override
  String get scheduleNameHint => 'Sueldo, alquiler, suscripción...';

  @override
  String get wholeNumbers => 'Solo números enteros.';

  @override
  String get automaticPosting => 'Registro automático';

  @override
  String get automaticPostingHint =>
      'Desactivado: confirmas cada movimiento. Activado: se registra al abrir o volver a la aplicación, o a medianoche si está abierta.';

  @override
  String get repeat => 'Repetir';

  @override
  String get daily => 'Cada día';

  @override
  String get weekly => 'Cada semana';

  @override
  String get monthly => 'Cada mes';

  @override
  String get yearly => 'Cada año';

  @override
  String get intervalBounds => 'De 1 a 999';

  @override
  String get firstDate => 'Primera fecha';

  @override
  String get datesFixed =>
      'La primera fecha y la repetición son fijas. Los cambios solo afectan a los movimientos sin registrar. Para cambiar la repetición, cancela y crea una programación nueva.';

  @override
  String get endDate => 'Fecha final (opcional)';

  @override
  String get automaticNote =>
      'Los automáticos registran este monto exacto en cada fecha atrasada. Puedes cambiar el monto al confirmar un movimiento. Al reanudar una programación en pausa, se te pregunta si omites las fechas atrasadas.';

  @override
  String get saveSchedule => 'Guardar programación';

  @override
  String saveScheduleFailed(String reason) {
    return 'No se pudo guardar la programación: $reason';
  }

  @override
  String postPastMessage(int count, String amount, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Al guardar se registran ahora $count movimientos de $amount, desde el $date.',
      one:
          'Al guardar se registra ahora 1 movimiento de $amount, desde el $date.',
    );
    return '$_temp0';
  }

  @override
  String decimalHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hasta $count decimales.',
      one: 'Hasta 1 decimal.',
    );
    return '$_temp0';
  }

  @override
  String everyN(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'day': 'Cada N días',
      'week': 'Cada N semanas',
      'month': 'Cada N meses',
      'other': 'Cada N años',
    });
    return '$_temp0';
  }

  @override
  String get confirmEntry => 'Confirmar movimiento';

  @override
  String get changesThisOnly =>
      'Solo cambia este movimiento, no la programación.';

  @override
  String get posting => 'Registrando...';

  @override
  String get postEntry => 'Registrar';

  @override
  String get skipping => 'Omitiendo...';

  @override
  String skipEntryFailed(String reason) {
    return 'No se pudo omitir el movimiento: $reason';
  }

  @override
  String postEntryFailed(String reason) {
    return 'No se pudo registrar el movimiento: $reason';
  }

  @override
  String get dueRetry => 'No se pudieron cargar los pendientes. Reintentar';

  @override
  String dueCount(int count) {
    return 'Pendientes ($count)';
  }

  @override
  String get viewAllSchedules => 'Ver todas las programaciones';

  @override
  String skipEntriesFailed(String reason) {
    return 'No se pudieron omitir los movimientos: $reason';
  }

  @override
  String postEntriesFailed(String reason) {
    return 'No se pudieron registrar los movimientos: $reason';
  }

  @override
  String entriesSince(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count movimientos desde el $date',
      one: 'Vence $date',
    );
    return '$_temp0';
  }

  @override
  String get archivedSkipOnly => 'Categoría archivada. Solo se puede omitir.';

  @override
  String get dueEntries => 'Pendientes';

  @override
  String get dueEntriesNote =>
      'Se registran con el monto y la fecha programados. Desmarca los que quieras cambiar o dejar para después. Los omitidos no se pueden recuperar.';

  @override
  String skipCount(int count) {
    return 'Omitir $count';
  }

  @override
  String postCount(int count) {
    return 'Registrar $count';
  }

  @override
  String savingsNotUpdated(String profile, String reason) {
    return 'No se pudo actualizar el ahorro de dinero sin usar de \"$profile\". Revisa los montos e inténtalo de nuevo.\n$reason';
  }

  @override
  String get retrySavings => 'Reintentar ahorro';

  @override
  String postingNeedsAttention(String profile, String reason) {
    return 'Los movimientos automáticos de \"$profile\" necesitan atención. Revisa las categorías de tus programaciones para poder registrarlos.\n$reason';
  }

  @override
  String get reviewSchedules => 'Revisar programaciones';

  @override
  String get allowNotifications =>
      'Permite las notificaciones de esta aplicación en los ajustes del teléfono.';

  @override
  String remindersFailed(String reason) {
    return 'No se pudieron cambiar los recordatorios: $reason';
  }

  @override
  String get dueReminders => 'Recordatorios de vencimiento';

  @override
  String get dueRemindersHint =>
      'A las 9:00 del día en que vence un movimiento programado. Se aplica a todos los perfiles.';

  @override
  String saveBudgetFailed(String reason) {
    return 'No se pudo guardar el presupuesto: $reason';
  }

  @override
  String get percentNote =>
      'Los porcentajes deben sumar 100%. Todos los ahorros cuentan para la meta de Ahorro, aparte de los gastos.';

  @override
  String usingBudgetFrom(String from, String to) {
    return 'Se usa el presupuesto de $from. Los cambios se aplican desde $to.';
  }

  @override
  String get saveBudget => 'Guardar presupuesto';

  @override
  String dueTodayOne(String name) {
    return '$name vence hoy';
  }

  @override
  String dueTodayMany(int count) {
    return '$count movimientos vencen hoy';
  }

  @override
  String get dueTodayBody => 'Abre la aplicación para confirmarlo u omitirlo.';

  @override
  String get dueChannelDescription => 'Movimientos programados que vencen';

  @override
  String updateRemindersFailed(String reason) {
    return 'No se pudieron actualizar los recordatorios: $reason';
  }
}
