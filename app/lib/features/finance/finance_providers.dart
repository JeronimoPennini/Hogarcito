import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formats.dart';
import '../../data/models/finance.dart';
import '../../data/repositories/finance_repository.dart';
import '../auth/auth_providers.dart';
import '../card/card_providers.dart';
import '../debts/debts_providers.dart';
import '../projection/projection_providers.dart';
import '../savings/savings_providers.dart';

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return FinanceRepository(ref.watch(supabaseProvider));
});

/// Mes que están mirando Inicio y Gastos a la vez.
class SelectedMonth extends Notifier<DateTime> {
  @override
  DateTime build() => Formats.monthStart(DateTime.now());

  void shift(int months) {
    state = Formats.addMonths(state, months);
  }
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, DateTime>(
  SelectedMonth.new,
);

final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(financeRepositoryProvider).fetchCategories();
});

final paymentMethodsProvider = FutureProvider<List<PaymentMethod>>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(financeRepositoryProvider).fetchPaymentMethods();
});

/// Gastos, ingresos y categorías del mes seleccionado.
final monthDataProvider = FutureProvider<MonthData>((ref) async {
  ref.watch(authStateProvider);
  final month = ref.watch(selectedMonthProvider);
  return ref.watch(financeRepositoryProvider).fetchMonth(month);
});

/// Escrituras de movimientos. Después de cada cambio refresca el mes.
class MovementActions {
  MovementActions(this._ref);

  final Ref _ref;

  FinanceRepository get _repo => _ref.read(financeRepositoryProvider);

  Future<void> addExpense({
    required DateTime period,
    required String categoryId,
    required double amount,
    String currency = 'ARS',
    DateTime? occurredOn,
    String? detail,
    String? paidBy,
  }) async {
    await _repo.addExpense(
      period: period,
      categoryId: categoryId,
      amount: amount,
      currency: currency,
      occurredOn: occurredOn,
      detail: detail,
      paidBy: paidBy,
    );
    _refresh();
  }

  Future<void> saveIncome({
    String? id,
    required DateTime period,
    required String categoryId,
    required double amount,
    String currency = 'ARS',
    DateTime? occurredOn,
    String? detail,
    String? receivedBy,
  }) async {
    await _repo.saveIncome(
      id: id,
      period: period,
      categoryId: categoryId,
      amount: amount,
      currency: currency,
      occurredOn: occurredOn,
      detail: detail,
      receivedBy: receivedBy,
    );
    _refresh();
  }

  Future<void> updateExpense({
    required String id,
    required String categoryId,
    required double amount,
    required String currency,
    DateTime? occurredOn,
    String? detail,
    String? paidBy,
  }) async {
    await _repo.updateExpense(
      id: id,
      categoryId: categoryId,
      amount: amount,
      currency: currency,
      occurredOn: occurredOn,
      detail: detail,
      paidBy: paidBy,
    );
    _refresh();
  }

  Future<void> deleteExpense(String id) async {
    await _repo.deleteExpense(id);
    _refresh();
    _ref.invalidate(savingsSnapshotProvider);
    _ref.invalidate(cardSnapshotProvider);
    _ref.invalidate(debtsSnapshotProvider);
  }

  Future<void> deleteIncome(String id) async {
    await _repo.deleteIncome(id);
    _refresh();
  }

  void _refresh() {
    _ref.invalidate(monthDataProvider);
    _ref.invalidate(projectionProvider);
  }
}

final movementActionsProvider = Provider<MovementActions>((ref) {
  return MovementActions(ref);
});

/// Alta y renombre de categorías. No se borran para no romper el histórico.
class CategoryActions {
  CategoryActions(this._ref);

  final Ref _ref;

  Future<String> add({
    required String kind,
    required String name,
    String? icon,
    String? color,
  }) async {
    final id = await _ref
        .read(financeRepositoryProvider)
        .addCategory(kind: kind, name: name, icon: icon, color: color);
    _refresh();
    return id;
  }

  Future<void> update(
    String id, {
    required String name,
    String? icon,
    String? color,
  }) async {
    await _ref
        .read(financeRepositoryProvider)
        .updateCategory(id, name: name, icon: icon, color: color);
    _refresh();
  }

  void _refresh() {
    _ref.invalidate(categoriesProvider);
    _ref.invalidate(monthDataProvider);
  }
}

final categoryActionsProvider = Provider<CategoryActions>((ref) {
  return CategoryActions(ref);
});
