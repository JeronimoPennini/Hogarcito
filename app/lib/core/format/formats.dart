import 'package:intl/intl.dart';

/// Formatos de la app: `$ 1.500.000`, `US$ 1.545,76`, `dd/mm/aaaa`.
abstract final class Formats {
  static final NumberFormat _ars = NumberFormat('#,##0', 'es_AR');
  static final NumberFormat _usd =
      NumberFormat('#,##0.00', 'es_AR');

  static const _months = <String>[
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

  static String ars(num value) => '\$ ${_ars.format(value)}';

  static String usd(num value) => 'US\$ ${_usd.format(value)}';

  /// `$ 1.500` o `US$ 1.500,00` según la moneda del movimiento.
  static String money(num value, String currency) =>
      currency == 'USD' ? usd(value) : ars(value);

  static String date(DateTime value) {
    final d = value.day.toString().padLeft(2, '0');
    final m = value.month.toString().padLeft(2, '0');
    return '$d/$m/${value.year}';
  }

  /// `Noviembre 2026`
  static String month(DateTime value) =>
      '${_months[value.month - 1]} ${value.year}';

  static String monthShort(DateTime value) => _months[value.month - 1];

  /// `Nov` para listas compactas de cuotas.
  static String monthAbbr(DateTime value) => _months[value.month - 1].substring(
        0,
        3,
      );

  static DateTime monthStart(DateTime value) =>
      DateTime(value.year, value.month);

  static DateTime addMonths(DateTime value, int months) =>
      DateTime(value.year, value.month + months);

  /// Convierte el `date` de Postgres (`yyyy-mm-dd`) a DateTime local.
  static DateTime? parseDate(Object? value) {
    if (value == null) return null;
    final text = value.toString();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text);
  }

  /// Etiqueta de período `yyyy-mm` a partir de un date de Postgres.
  static String periodKey(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}';

  /// `2026-11` -> `01/11/2026`
  static DateTime parsePeriod(String value) {
    final parts = value.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  /// Formato editable con puntitos de miles y coma decimal (`1.500,5`).
  static String formatEditableAmount(double value) {
    final isWhole = value == value.roundToDouble();
    if (isWhole) {
      return _ars.format(value.round());
    }
    final formatted = _usd.format(value);
    return formatted.replaceFirst(RegExp(r',?0+$'), '');
  }

  /// Acepta lo que la gente escribe: `150000`, `150.000`, `1.500,50`.
  /// Devuelve null si no hay un número válido.
  static double? parseAmount(String raw) {
    var text = raw.trim().replaceAll(RegExp(r'[^0-9.,]'), '');
    if (text.isEmpty) return null;

    if (text.contains(',')) {
      text = text.replaceAll('.', '').replaceAll(',', '.');
    } else {
      final parts = text.split('.');
      // Si el último grupo tiene 3 dígitos, los puntos son separadores de miles.
      if (parts.length > 1 && parts.last.length == 3) {
        text = parts.join();
      }
    }

    final value = double.tryParse(text);
    if (value == null || value <= 0) return null;
    return value;
  }
}
