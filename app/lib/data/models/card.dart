import 'dart:math' as math;

import '../../core/format/formats.dart';

/// Reparte un total en cuotas iguales sin perder centavos: la suma de todas
/// las cuotas da exactamente el total.
List<double> splitInstallments(double total, int count) {
  if (count <= 0) return const [];
  final cents = (total * 100).round();
  final base = cents ~/ count;
  final rest = cents % count;
  return List.generate(
    count,
    (index) => (base + (index < rest ? 1 : 0)) / 100,
  );
}

/// Una cuota ya programada de una compra.
class CardInstallment {
  const CardInstallment({
    required this.purchaseId,
    required this.period,
    required this.amount,
  });

  final String purchaseId;
  final DateTime period;
  final double amount;

  factory CardInstallment.fromMap(Map<String, dynamic> map) {
    return CardInstallment(
      purchaseId: map['purchase_id'] as String,
      period: Formats.parseDate(map['period_month'])!,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Compra con tarjeta. `totalAmount` puede ser null: total pendiente de
/// completar (así viene la compra "Optica club" del Excel).
class CardPurchase {
  const CardPurchase({
    required this.id,
    required this.product,
    required this.installments,
    required this.firstPeriod,
    this.categoryId,
    this.totalAmount,
    this.notes,
    this.rows = const [],
  });

  final String id;
  final String product;
  final String? categoryId;
  final double? totalAmount;
  final int installments;
  final DateTime firstPeriod;
  final String? notes;

  /// Cuotas cargadas, ordenadas por mes.
  final List<CardInstallment> rows;

  bool get isPendingTotal => totalAmount == null;

  double? get installmentAmount =>
      totalAmount == null ? null : totalAmount! / installments;

  DateTime? get lastPeriod {
    if (rows.isEmpty) return null;
    return rows.map((row) => row.period).reduce((a, b) => a.isAfter(b) ? a : b);
  }

  double amountFor(DateTime month) {
    var total = 0.0;
    for (final row in rows) {
      if (row.period.year == month.year && row.period.month == month.month) {
        total += row.amount;
      }
    }
    return total;
  }

  factory CardPurchase.fromMap(
    Map<String, dynamic> map,
    List<CardInstallment> rows,
  ) {
    return CardPurchase(
      id: map['id'] as String,
      product: (map['product'] as String?) ?? 'Compra',
      categoryId: map['category_id'] as String?,
      totalAmount: (map['total_amount'] as num?)?.toDouble(),
      installments: (map['installments'] as num?)?.toInt() ?? 1,
      firstPeriod: Formats.parseDate(map['first_period'])!,
      notes: map['notes'] as String?,
      rows: rows,
    );
  }
}

/// Resumen guardado de un mes (otras cargas y sellos).
class CardStatement {
  const CardStatement({
    required this.id,
    required this.period,
    required this.otherCharges,
    required this.stampRate,
    this.paidAmount,
    this.paidOn,
  });

  final String id;
  final DateTime period;
  final double otherCharges;
  final double stampRate;
  final double? paidAmount;
  final DateTime? paidOn;

  factory CardStatement.fromMap(Map<String, dynamic> map) {
    return CardStatement(
      id: map['id'] as String,
      period: Formats.parseDate(map['period_month'])!,
      otherCharges: (map['other_charges'] as num?)?.toDouble() ?? 0,
      stampRate: (map['stamp_tax_rate'] as num?)?.toDouble() ?? 0.012,
      paidAmount: (map['paid_amount'] as num?)?.toDouble(),
      paidOn: Formats.parseDate(map['paid_on']),
    );
  }
}

/// Gasto que pagó un resumen (uno solo por resumen).
class CardPayment {
  const CardPayment({
    required this.expenseId,
    required this.amount,
    required this.source,
  });

  final String expenseId;
  final double amount;
  final String source;

  bool get isFromApp => source == 'card_payment';

  factory CardPayment.fromMap(Map<String, dynamic> map) {
    return CardPayment(
      expenseId: map['id'] as String,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      source: (map['source'] as String?) ?? 'manual',
    );
  }
}

/// Todos los datos de tarjeta del hogar, para calcular cualquier mes sin
/// volver a consultar.
class CardSnapshot {
  const CardSnapshot({
    required this.purchases,
    required this.statements,
    required this.payments,
  });

  final List<CardPurchase> purchases;

  /// Resúmenes por `yyyy-MM`.
  final Map<String, CardStatement> statements;

  /// Pagos por id de resumen.
  final Map<String, CardPayment> payments;

  static const defaultStampRate = 0.012;

  CardMonthSummary summaryFor(DateTime month) {
    final key = Formats.periodKey(month);
    final statement = statements[key];
    final payment = statement == null ? null : payments[statement.id];

    final lines = <CardLine>[];
    for (final purchase in purchases) {
      final amount = purchase.amountFor(month);
      if (amount != 0) {
        lines.add(CardLine(purchase: purchase, amount: amount));
      }
    }
    lines.sort((a, b) => b.amount.compareTo(a.amount));

    final otherCharges = statement?.otherCharges ?? 0;
    final rate = statement?.stampRate ?? defaultStampRate;
    final subtotal =
        lines.fold(0.0, (sum, line) => sum + line.amount) + otherCharges;
    final stampTax = _round2(subtotal * rate);

    final paidAmount = statement?.paidAmount ?? payment?.amount;

    return CardMonthSummary(
      month: month,
      lines: lines,
      otherCharges: otherCharges,
      stampRate: rate,
      subtotal: subtotal,
      stampTax: stampTax,
      total: subtotal + stampTax,
      paidAmount: paidAmount,
      paidOn: statement?.paidOn,
      canUndo: payment?.isFromApp ?? false,
    );
  }
}

class CardLine {
  const CardLine({required this.purchase, required this.amount});

  final CardPurchase purchase;
  final double amount;
}

/// Lo que hay que pagar en un mes.
class CardMonthSummary {
  const CardMonthSummary({
    required this.month,
    required this.lines,
    required this.otherCharges,
    required this.stampRate,
    required this.subtotal,
    required this.stampTax,
    required this.total,
    this.paidAmount,
    this.paidOn,
    this.canUndo = false,
  });

  final DateTime month;
  final List<CardLine> lines;
  final double otherCharges;
  final double stampRate;
  final double subtotal;
  final double stampTax;
  final double total;
  final double? paidAmount;
  final DateTime? paidOn;
  final bool canUndo;

  bool get isPaid => paidAmount != null;
  bool get isDifferent => isPaid && (paidAmount! - total).abs() >= 0.5;
}

double _round2(double value) => (value * 100).roundToDouble() / 100;

/// Meses que abarca la matriz, desde el mes pedido.
List<DateTime> matrixMonths(DateTime start, {int count = 7}) {
  return List.generate(count, (index) => Formats.addMonths(start, index));
}

/// Último mes con alguna cuota cargada (para no mostrar una matriz infinita).
DateTime? lastCardPeriod(CardSnapshot snapshot) {
  DateTime? last;
  for (final purchase in snapshot.purchases) {
    final purchaseLast = purchase.lastPeriod;
    if (purchaseLast == null) continue;
    if (last == null || purchaseLast.isAfter(last)) last = purchaseLast;
  }
  return last;
}

int monthsBetween(DateTime from, DateTime to) {
  final months = (to.year - from.year) * 12 + (to.month - from.month);
  return math.max(0, months);
}
