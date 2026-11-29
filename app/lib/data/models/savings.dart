import '../../core/format/formats.dart';

/// Un aporte (o retiro) de ahorro. El monto siempre es positivo; `direction`
/// dice si la plata entró o salió.
class SavingsMovement {
  const SavingsMovement({
    required this.id,
    required this.period,
    required this.currency,
    required this.instrumentCategoryId,
    required this.amount,
    this.occurredOn,
    this.direction = 'in',
    this.contributorId,
    this.notes,
  });

  final String id;
  final DateTime period;
  final DateTime? occurredOn;
  final String currency;
  final String instrumentCategoryId;
  final double amount;
  final String direction;
  final String? contributorId;
  final String? notes;

  bool get isIn => direction == 'in';
  bool get isArs => currency == 'ARS';

  DateTime get shownDate => occurredOn ?? period;

  factory SavingsMovement.fromMap(Map<String, dynamic> map) {
    return SavingsMovement(
      id: map['id'] as String,
      period: Formats.parseDate(map['period_month'])!,
      occurredOn: Formats.parseDate(map['occurred_on']),
      currency: (map['currency'] as String?) ?? 'ARS',
      instrumentCategoryId: map['instrument_category_id'] as String,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      direction: (map['direction'] as String?) ?? 'in',
      contributorId: map['contributor_id'] as String?,
      notes: map['notes'] as String?,
    );
  }
}

/// Todos los ahorros del hogar y la cotización cargada por mes.
class SavingsSnapshot {
  const SavingsSnapshot({required this.movements, required this.rates});

  final List<SavingsMovement> movements;

  /// `yyyy-MM` -> cotización del dólar.
  final Map<String, double> rates;

  double _balance(String currency) {
    var total = 0.0;
    for (final movement in movements) {
      if (movement.currency != currency) continue;
      total += movement.isIn ? movement.amount : -movement.amount;
    }
    return total;
  }

  double get arsBalance => _balance('ARS');
  double get usdBalance => _balance('USD');

  double? rateFor(DateTime month) => rates[Formats.periodKey(month)];

  List<SavingsMovement> forMonth(DateTime month) {
    final list = movements
        .where(
          (movement) =>
              movement.period.year == month.year &&
              movement.period.month == month.month,
        )
        .toList()
      ..sort((a, b) => b.shownDate.compareTo(a.shownDate));
    return list;
  }

  double monthIn(DateTime month, String currency) => _monthSum(
        month,
        currency,
        incoming: true,
      );

  double monthOut(DateTime month, String currency) => _monthSum(
        month,
        currency,
        incoming: false,
      );

  /// Cuánto suman los dólares guardados a la cotización del mes.
  double? usdInArs(DateTime month) {
    final rate = rateFor(month);
    if (rate == null) return null;
    return usdBalance * rate;
  }

  double? totalInArs(DateTime month) {
    final usd = usdInArs(month);
    if (usd == null) return null;
    return arsBalance + usd;
  }

  double _monthSum(
    DateTime month,
    String currency, {
    required bool incoming,
  }) {
    var total = 0.0;
    for (final movement in forMonth(month)) {
      if (movement.currency != currency) continue;
      if (movement.isIn == incoming) total += movement.amount;
    }
    return total;
  }
}
