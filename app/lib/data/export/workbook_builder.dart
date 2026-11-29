import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../core/format/formats.dart';
import '../models/finance.dart';

/// Gasto fijo recurrente tal como está en la base.
class ExportFixedTemplate {
  const ExportFixedTemplate({
    required this.name,
    required this.amount,
    this.isExternal = false,
  });

  final String name;
  final double amount;
  final bool isExternal;
}

/// Arma el libro `.xlsx` con la misma estructura que el Excel del hogar:
/// una hoja por mes, más Tarjeta de credito, Ahorros, CHECK POINT y
/// Categorías. Los totales son fórmulas reales (SUM y SUMIFS), no números
/// calculados por la app.
class WorkbookBuilder {
  WorkbookBuilder._();

  static const _monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static final _money = NumFormat.custom(formatCode: '#,##0.00');
  static final _date = NumFormat.custom(formatCode: 'dd/mm/yyyy');

  static String monthName(DateTime month) =>
      _monthNames[month.month - 1];

  static Uint8List build({
    required String householdName,
    required List<MonthData> months,
    required List<ExportFixedTemplate> fixedTemplates,
  }) {
    final ordered = [...months]
      ..sort((a, b) => a.month.compareTo(b.month));
    final book = Excel.createExcel();
    final defaultSheet = book.getDefaultSheet() ?? 'Sheet1';

    if (ordered.isEmpty) {
      book.rename(defaultSheet, 'Categorías');
      _writeCategories(book, 'Categorías', const []);
      return _encode(book);
    }

    final usedNames = <String>{};
    for (var index = 0; index < ordered.length; index++) {
      final data = ordered[index];
      final name = _uniqueSheetName(
        _sheetName(data.month, ordered),
        usedNames,
      );
      if (index == 0) {
        book.rename(defaultSheet, name);
      }
      _writeMonth(book, name, data, fixedTemplates);
    }

    _writeCard(book, 'Tarjeta de credito', ordered);
    _writeSavings(book, 'Ahorros', ordered);
    _writeCheckPoint(book, 'CHECK POINT');
    final expenseCategories = ordered.first.categories
        .where((category) => category.kind == 'expense')
        .toList();
    _writeCategories(book, 'Categorías', expenseCategories);

    return _encode(book);
  }

  static Uint8List _encode(Excel book) {
    final bytes = book.encode();
    if (bytes == null) {
      throw StateError('No se pudo generar el archivo Excel.');
    }
    return Uint8List.fromList(bytes);
  }

  static String _sheetName(DateTime month, List<MonthData> all) {
    final sameNameInOtherYear =
        all.any((m) => m.month.month == month.month && m.month.year != month.year);
    final name = monthName(month);
    return sameNameInOtherYear ? '$name ${month.year}' : name;
  }

  static String _uniqueSheetName(String base, Set<String> used) {
    var name = base;
    var suffix = 2;
    while (used.contains(name)) {
      name = '$base ($suffix)';
      suffix++;
    }
    used.add(name);
    return name;
  }

  static void _writeMonth(
    Excel book,
    String sheet,
    MonthData data,
    List<ExportFixedTemplate> fixedTemplates,
  ) {
    final expenses = [...data.expenses]
      ..sort((a, b) {
        final byDate = a.shownDate.compareTo(b.shownDate);
        return byDate != 0 ? byDate : (a.detail ?? '').compareTo(b.detail ?? '');
      });
    final incomes = [...data.incomes]
      ..sort((a, b) {
        final byDate = a.shownDate.compareTo(b.shownDate);
        return byDate != 0 ? byDate : (a.detail ?? '').compareTo(b.detail ?? '');
      });

    void text(String cell, String value, {CellStyle? style}) {
      book.updateCell(
        sheet,
        CellIndex.indexByString(cell),
        TextCellValue(value),
        cellStyle: style,
      );
    }

    void number(String cell, double value, {CellStyle? style}) {
      book.updateCell(
        sheet,
        CellIndex.indexByString(cell),
        DoubleCellValue(value),
        cellStyle: style ?? CellStyle(numberFormat: _money),
      );
    }

    void formula(String cell, String value, {CellStyle? style}) {
      book.updateCell(
        sheet,
        CellIndex.indexByString(cell),
        FormulaCellValue(value),
        cellStyle: style ?? CellStyle(numberFormat: _money),
      );
    }

    final bold = CellStyle(bold: true);
    final boldMoney = CellStyle(bold: true, numberFormat: _money);
    final labelStyle = CellStyle(italic: true);

    text('A1', 'GASTOS PUNTUALES', style: CellStyle(bold: true, fontSize: 14));
    book.merge(
      sheet,
      CellIndex.indexByString('A1'),
      CellIndex.indexByString('D2'),
    );

    text('A4', 'Fecha', style: bold);
    text('B4', 'Categoría', style: bold);
    text('C4', 'Detalle', style: bold);
    text('D4', 'Monto', style: bold);
    text('E4', 'Moneda', style: bold);
    text('F4', 'TOTAL GASTOS', style: bold);
    text('I4', 'TOTAL INGRESOS', style: bold);

    final firstExpenseRow = 5;
    final lastExpenseRow = firstExpenseRow + expenses.length - 1;
    for (var i = 0; i < expenses.length; i++) {
      final expense = expenses[i];
      final row = firstExpenseRow + i;
      book.updateCell(
        sheet,
        CellIndex.indexByString('A$row'),
        DateTimeCellValue.fromDateTime(expense.shownDate),
        cellStyle: CellStyle(numberFormat: _date),
      );
      text('B$row', _categoryName(data, expense.categoryId));
      text('C$row', expense.detail ?? '');
      number('D$row', expense.amount);
      text('E$row', expense.currency);
    }

    final expenseRange = '\$D\$5:\$D\$${lastExpenseRow < firstExpenseRow ? firstExpenseRow : lastExpenseRow}';
    final currencyRange = '\$E\$5:\$E\$${lastExpenseRow < firstExpenseRow ? firstExpenseRow : lastExpenseRow}';

    // Bloque de gastos por categoría, igual que en el Excel original.
    text('F6', 'Gastos fijos', style: labelStyle);
    text('G6', 'Real', style: labelStyle);

    final expensesCategories = data.categories
        .where((category) => category.kind == 'expense')
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    var row = 7;
    for (final category in expensesCategories) {
      text('F$row', category.name);
      formula(
        'G$row',
        'SUMIFS($expenseRange,\$B\$5:\$B\$${lastExpenseRow < firstExpenseRow ? firstExpenseRow : lastExpenseRow},F$row,'
        '$currencyRange,"ARS")',
      );
      row++;
    }
    final categoriesLastRow = row - 1;

    formula('G4', 'SUM(G7:G$categoriesLastRow)', style: boldMoney);

    text('F${row + 1}', 'Gastos en dólares (sin convertir)', style: labelStyle);
    formula(
      'G${row + 1}',
      'SUMIFS($expenseRange,$currencyRange,"USD")',
    );

    // Gastos fijos estimados del hogar, para comparar contra lo real.
    var fixedRow = row + 3;
    text('F$fixedRow', 'Gastos fijos (estimado)', style: labelStyle);
    fixedRow++;
    for (final template in fixedTemplates) {
      text('F$fixedRow', template.name);
      number('G$fixedRow', template.amount);
      fixedRow++;
    }

    // Detalle de ingresos, necesario para que J6:J11 sean fórmulas.
    final incomeTitleRow =
        (lastExpenseRow < firstExpenseRow ? firstExpenseRow : lastExpenseRow) + 4;
    text('A$incomeTitleRow', 'INGRESOS', style: bold);
    final incomeHeaderRow = incomeTitleRow + 1;
    text('A$incomeHeaderRow', 'Fecha', style: bold);
    text('B$incomeHeaderRow', 'Categoría', style: bold);
    text('C$incomeHeaderRow', 'Detalle', style: bold);
    text('D$incomeHeaderRow', 'Monto', style: bold);
    text('E$incomeHeaderRow', 'Moneda', style: bold);

    final firstIncomeRow = incomeHeaderRow + 1;
    for (var i = 0; i < incomes.length; i++) {
      final income = incomes[i];
      final incomeRow = firstIncomeRow + i;
      book.updateCell(
        sheet,
        CellIndex.indexByString('A$incomeRow'),
        DateTimeCellValue.fromDateTime(income.shownDate),
        cellStyle: CellStyle(numberFormat: _date),
      );
      text('B$incomeRow', _categoryName(data, income.categoryId));
      text(
        'C$incomeRow',
        income.isCarryover
            ? '${income.detail ?? 'Arrastre'} (mes anterior)'
            : (income.detail ?? ''),
      );
      number('D$incomeRow', income.amount);
      text('E$incomeRow', income.currency);
    }
    final lastIncomeRow = firstIncomeRow + incomes.length - 1;

    final incomesCategories = data.categories
        .where((category) => category.kind == 'income')
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    var incomeTotalRow = 6;
    for (final category in incomesCategories) {
      text('I$incomeTotalRow', category.name);
      formula(
        'J$incomeTotalRow',
        incomes.isEmpty
            ? '0'
            : 'SUMIFS(\$D\$$firstIncomeRow:\$D\$$lastIncomeRow,'
                '\$B\$$firstIncomeRow:\$B\$$lastIncomeRow,I$incomeTotalRow,'
                '\$E\$$firstIncomeRow:\$E\$$lastIncomeRow,"ARS")',
      );
      incomeTotalRow++;
    }
    final incomesLastTotalRow = incomeTotalRow - 1;
    formula('J4', 'SUM(J6:J$incomesLastTotalRow)', style: boldMoney);

    text('I13', 'Nos queda de plata', style: bold);
    formula('J13', 'J4-G4', style: boldMoney);
  }

  static String _categoryName(MonthData data, String categoryId) {
    return data.categoryOf(categoryId)?.name ?? 'Sin categoría';
  }

  static void _writeCard(Excel book, String sheet, List<MonthData> months) {
    book.updateCell(
      sheet,
      CellIndex.indexByString('A1'),
      TextCellValue('TARJETA DE CREDITO'),
      cellStyle: CellStyle(bold: true, fontSize: 14),
    );
    book.merge(
      sheet,
      CellIndex.indexByString('A1'),
      CellIndex.indexByString('E1'),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B4'),
      TextCellValue('Producto'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B5'),
      TextCellValue('Cuotas'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B6'),
      TextCellValue('Total'),
      cellStyle: CellStyle(bold: true),
    );

    // Las compras en cuotas se completan en la Fase 3. La hoja mantiene la
    // estructura y las fórmulas del resumen para que no haya que rearmarla.
    var row = 9;
    for (final month in months) {
      final name = monthName(month.month);
      book.updateCell(
        sheet,
        CellIndex.indexByString('A$row'),
        TextCellValue(name),
      );
      book.updateCell(
        sheet,
        CellIndex.indexByString('N$row'),
        FormulaCellValue('SUM(C$row:M$row)'),
        cellStyle: CellStyle(numberFormat: _money),
      );
      book.updateCell(
        sheet,
        CellIndex.indexByString('O$row'),
        FormulaCellValue('0.012*N$row'),
        cellStyle: CellStyle(numberFormat: _money),
      );
      book.updateCell(
        sheet,
        CellIndex.indexByString('B$row'),
        FormulaCellValue('SUM(N$row:O$row)'),
        cellStyle: CellStyle(numberFormat: _money),
      );
      row++;
    }
    book.updateCell(
      sheet,
      CellIndex.indexByString('O8'),
      TextCellValue('Impuesto al sello'),
    );
  }

  static void _writeSavings(Excel book, String sheet, List<MonthData> months) {
    book.updateCell(
      sheet,
      CellIndex.indexByString('A2'),
      TextCellValue('TODOS LOS AHORROS EN PESOS'),
      cellStyle: CellStyle(bold: true, fontSize: 14),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A5'),
      TextCellValue('DOLAR'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A8'),
      TextCellValue('TOTAL dolares'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B8'),
      FormulaCellValue('SUM(B13:B20)'),
      cellStyle: CellStyle(numberFormat: _money),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A9'),
      TextCellValue('Dólar hoy'),
      cellStyle: CellStyle(italic: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('C12'),
      TextCellValue('físicos'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('G12'),
      TextCellValue('PLAZO FIJO'),
      cellStyle: CellStyle(bold: true),
    );

    var row = 13;
    for (final month in months) {
      book.updateCell(
        sheet,
        CellIndex.indexByString('A$row'),
        TextCellValue(monthName(month.month)),
      );
      book.updateCell(
        sheet,
        CellIndex.indexByString('B$row'),
        FormulaCellValue('SUM(C$row:D$row)'),
        cellStyle: CellStyle(numberFormat: _money),
      );
      book.updateCell(
        sheet,
        CellIndex.indexByString('F$row'),
        FormulaCellValue('SUM(G$row:H$row)'),
        cellStyle: CellStyle(numberFormat: _money),
      );
      row++;
    }
  }

  static void _writeCheckPoint(Excel book, String sheet) {
    book.updateCell(
      sheet,
      CellIndex.indexByString('A1'),
      TextCellValue('CHECK POINT'),
      cellStyle: CellStyle(bold: true, fontSize: 14),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A4'),
      TextCellValue('LARA'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B4'),
      TextCellValue('Naranja'),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A10'),
      TextCellValue('JERO'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B10'),
      TextCellValue('Naranja'),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A14'),
      TextCellValue('COMPARTIDO'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B14'),
      TextCellValue('Naranja cuenta'),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A16'),
      TextCellValue('Efectivo'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('A18'),
      TextCellValue('Total REAL'),
      cellStyle: CellStyle(bold: true),
    );
    book.updateCell(
      sheet,
      CellIndex.indexByString('B18'),
      FormulaCellValue('SUM(C4:C16)'),
      cellStyle: CellStyle(bold: true, numberFormat: _money),
    );
  }

  static void _writeCategories(
    Excel book,
    String sheet,
    List<Category> categories,
  ) {
    final ordered = [...categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    var row = 1;
    for (final category in ordered) {
      book.updateCell(
        sheet,
        CellIndex.indexByString('A$row'),
        TextCellValue(category.name),
      );
      row++;
    }
  }
}

/// Nombres de archivo prolijos: `hogarcito-noviembre-2026.xlsx`.
String exportFileName(DateTime month) {
  const names = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return 'hogarcito-${names[month.month - 1]}-${month.year}.xlsx';
}

String periodLabel(DateTime month) => Formats.month(month);
