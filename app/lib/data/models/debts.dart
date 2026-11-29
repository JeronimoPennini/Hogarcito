import '../../core/format/formats.dart';

/// Una cuota del plan de pagos de una deuda.
class DebtInstallment {
  const DebtInstallment({
    required this.id,
    required this.debtId,
    required this.period,
    required this.amount,
    this.paidAmount = 0,
    this.paidOn,
    this.paidBy,
    this.notes,
  });

  final String id;
  final String debtId;
  final DateTime period;
  final double amount;
  final double paidAmount;
  final DateTime? paidOn;
  final String? paidBy;
  final String? notes;

  bool get isPaid => paidAmount + 0.005 >= amount;
  double get pending => isPaid ? 0 : amount - paidAmount;

  factory DebtInstallment.fromMap(Map<String, dynamic> map) {
    return DebtInstallment(
      id: map['id'] as String,
      debtId: map['debt_id'] as String,
      period: Formats.parseDate(map['period_month'])!,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (map['paid_amount'] as num?)?.toDouble() ?? 0,
      paidOn: Formats.parseDate(map['paid_on']),
      paidBy: map['paid_by'] as String?,
      notes: map['notes'] as String?,
    );
  }
}

/// Deuda con su plan de cuotas. El monto y la moneda no se convierten: una
/// deuda en dólares se lleva en dólares.
class Debt {
  const Debt({
    required this.id,
    required this.name,
    required this.currency,
    required this.originalAmount,
    this.categoryId,
    this.creditor,
    this.notes,
    this.installments = const [],
  });

  final String id;
  final String name;
  final String currency;
  final double originalAmount;
  final String? categoryId;
  final String? creditor;
  final String? notes;
  final List<DebtInstallment> installments;

  bool get isUsd => currency == 'USD';

  List<DebtInstallment> get sortedInstallments {
    final list = [...installments]
      ..sort((a, b) => a.period.compareTo(b.period));
    return list;
  }

  double get paidTotal =>
      installments.fold(0.0, (sum, item) => sum + item.paidAmount);

  double get pendingTotal =>
      installments.fold(0.0, (sum, item) => sum + item.pending);

  int get paidCount => installments.where((item) => item.isPaid).length;

  double get progress {
    if (originalAmount <= 0) return 0;
    return (paidTotal / originalAmount).clamp(0.0, 1.0).toDouble();
  }

  DebtInstallment? get nextPending {
    for (final installment in sortedInstallments) {
      if (!installment.isPaid) return installment;
    }
    return null;
  }

  factory Debt.fromMap(
    Map<String, dynamic> map, {
    List<DebtInstallment> installments = const [],
  }) {
    return Debt(
      id: map['id'] as String,
      name: map['name'] as String,
      currency: (map['currency'] as String?) ?? 'ARS',
      originalAmount: (map['original_amount'] as num?)?.toDouble() ?? 0,
      categoryId: map['category_id'] as String?,
      creditor: map['creditor'] as String?,
      notes: map['notes'] as String?,
      installments: installments,
    );
  }
}

/// Deudas activas del hogar.
class DebtsSnapshot {
  const DebtsSnapshot({this.debts = const []});

  final List<Debt> debts;

  double pendingFor(String currency) => debts
      .where((debt) => debt.currency == currency)
      .fold(0.0, (sum, debt) => sum + debt.pendingTotal);

  double get pendingArs => pendingFor('ARS');
  double get pendingUsd => pendingFor('USD');

  int get paidCount =>
      debts.fold(0, (sum, debt) => sum + debt.paidCount);

  int get totalCount =>
      debts.fold(0, (sum, debt) => sum + debt.installments.length);

  /// La próxima cuota que falta pagar, de cualquier deuda.
  DebtInstallment? get nextInstallment {
    DebtInstallment? next;
    for (final debt in debts) {
      final installment = debt.nextPending;
      if (installment == null) continue;
      if (next == null || installment.period.isBefore(next.period)) {
        next = installment;
      }
    }
    return next;
  }

  Debt? debtOf(String debtId) {
    for (final debt in debts) {
      if (debt.id == debtId) return debt;
    }
    return null;
  }
}
