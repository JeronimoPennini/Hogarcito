import '../../core/format/formats.dart';

/// Categoría de gasto, ingreso, ahorro o deuda.
class Category {
  const Category({
    required this.id,
    required this.kind,
    required this.name,
    this.icon,
    this.color,
    this.sortOrder = 0,
  });

  final String id;
  final String kind;
  final String name;
  final String? icon;
  final String? color;
  final int sortOrder;

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      kind: map['kind'] as String,
      name: map['name'] as String,
      icon: map['icon'] as String?,
      color: map['color'] as String?,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Medio de pago: efectivo, transferencia, tarjeta, etc.
class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.name,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final int sortOrder;

  factory PaymentMethod.fromMap(Map<String, dynamic> map) {
    return PaymentMethod(
      id: map['id'] as String,
      name: map['name'] as String,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Un gasto del hogar. `amount` solo es comparable dentro de su moneda.
class Expense {
  const Expense({
    required this.id,
    required this.period,
    required this.categoryId,
    required this.amount,
    required this.currency,
    this.occurredOn,
    this.detail,
    this.paidBy,
    this.paymentMethodId,
    this.source = 'manual',
    this.cardStatementId,
    this.debtInstallmentId,
    this.savingsMovementId,
    this.isPending = false,
  });

  final String id;
  final DateTime period;
  final String categoryId;
  final double amount;
  final String currency;
  final DateTime? occurredOn;
  final String? detail;
  final String? paidBy;
  final String? paymentMethodId;
  final String source;
  final String? cardStatementId;
  final String? debtInstallmentId;
  final String? savingsMovementId;
  final bool isPending;

  bool get isArs => currency == 'ARS';

  /// Fecha a mostrar: la del gasto si existe, si no la del período.
  DateTime get shownDate => occurredOn ?? period;

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      period: Formats.parseDate(map['period_month'])!,
      categoryId: map['category_id'] as String,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currency: (map['currency'] as String?) ?? 'ARS',
      occurredOn: Formats.parseDate(map['occurred_on']),
      detail: map['detail'] as String?,
      paidBy: map['paid_by'] as String?,
      paymentMethodId: map['payment_method_id'] as String?,
      source: (map['source'] as String?) ?? 'manual',
      cardStatementId: map['card_statement_id'] as String?,
      debtInstallmentId: map['debt_installment_id'] as String?,
      savingsMovementId: map['savings_movement_id'] as String?,
      isPending: (map['is_pending'] as bool?) ?? false,
    );
  }
}

/// Un ingreso del hogar. `carryover` es plata que vino del mes anterior.
class Income {
  const Income({
    required this.id,
    required this.period,
    required this.categoryId,
    required this.amount,
    required this.currency,
    this.occurredOn,
    this.detail,
    this.receivedBy,
    this.kind = 'normal',
    this.isManualOverride = false,
    this.isPending = false,
  });

  final String id;
  final DateTime period;
  final String categoryId;
  final double amount;
  final String currency;
  final DateTime? occurredOn;
  final String? detail;
  final String? receivedBy;
  final String kind;
  final bool isManualOverride;
  final bool isPending;

  bool get isArs => currency == 'ARS';
  bool get isCarryover => kind == 'carryover';

  DateTime get shownDate => occurredOn ?? period;

  factory Income.fromMap(Map<String, dynamic> map) {
    return Income(
      id: map['id'] as String,
      period: Formats.parseDate(map['period_month'])!,
      categoryId: map['category_id'] as String,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currency: (map['currency'] as String?) ?? 'ARS',
      occurredOn: Formats.parseDate(map['occurred_on']),
      detail: map['detail'] as String?,
      receivedBy: map['received_by'] as String?,
      kind: (map['kind'] as String?) ?? 'normal',
      isManualOverride: (map['is_manual_override'] as bool?) ?? false,
      isPending: (map['is_pending'] as bool?) ?? false,
    );
  }
}

/// Todo lo que necesita una pantalla para mostrar un mes.
class MonthData {
  const MonthData({
    required this.month,
    required this.expenses,
    required this.incomes,
    required this.categories,
  });

  final DateTime month;
  final List<Expense> expenses;
  final List<Income> incomes;
  final List<Category> categories;

  Category? categoryOf(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  double get expensesArs => _sum('ARS');
  double get expensesUsd => _sum('USD');

  /// Los ingresos "Plata del mes pasado" no se suman como ingreso nuevo.
  double get incomesArs => incomes
      .where((i) => i.isArs && !i.isCarryover)
      .fold(0.0, (sum, i) => sum + i.amount);

  double get carryoverArs => incomes
      .where((i) => i.isArs && i.isCarryover)
      .fold(0.0, (sum, i) => sum + i.amount);

  /// Ahorro = todo lo cargado con la categoría "Ahorros". Es gasto del mes,
  /// pero se muestra aparte porque no es consumo.
  double get savingsArs {
    var total = 0.0;
    for (final expense in expenses) {
      if (expense.isArs &&
          categoryOf(expense.categoryId)?.name.trim().toLowerCase() ==
              'ahorros') {
        total += expense.amount;
      }
    }
    return total;
  }

  double get balanceArs => incomesArs + carryoverArs - expensesArs;

  /// Gastos ordenados del más nuevo al más viejo.
  List<Expense> get recentExpenses {
    final sorted = [...expenses]
      ..sort((a, b) => b.shownDate.compareTo(a.shownDate));
    return sorted;
  }

  double _sum(String currency) {
    return expenses
        .where((e) => e.currency == currency)
        .fold(0.0, (sum, e) => sum + e.amount);
  }
}
