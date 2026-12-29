import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/format/formats.dart';
import '../export/workbook_builder.dart';
import '../models/finance.dart';

/// Acceso a los movimientos del hogar. Toda la seguridad vive en Supabase
/// (RLS por `household_id`), acá sólo se arman las consultas.
class FinanceRepository {
  FinanceRepository(this._client);

  final SupabaseClient _client;

  static const _expenseColumns =
      'id, period_month, occurred_on, category_id, detail, amount, currency, '
      'paid_by, payment_method_id, source, card_statement_id, '
      'debt_installment_id, savings_movement_id, is_pending';

  static const _incomeColumns =
      'id, period_month, occurred_on, category_id, detail, amount, currency, '
      'received_by, kind, is_manual_override, is_pending';

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<List<Category>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select('id, kind, name, icon, color, sort_order')
        .eq('is_active', true)
        .order('kind')
        .order('sort_order');
    return rows.map(Category.fromMap).toList();
  }

  Future<List<PaymentMethod>> fetchPaymentMethods() async {
    final rows = await _client
        .from('payment_methods')
        .select('id, name, sort_order')
        .eq('is_active', true)
        .order('sort_order');
    return rows.map(PaymentMethod.fromMap).toList();
  }

  Future<MonthData> fetchMonth(DateTime month) async {
    final period = '${Formats.periodKey(month)}-01';

    final expenseRows = await _client
        .from('expenses')
        .select(_expenseColumns)
        .eq('period_month', period)
        .filter('deleted_at', 'is', null)
        .order('occurred_on', ascending: false);

    final incomeRows = await _client
        .from('incomes')
        .select(_incomeColumns)
        .eq('period_month', period)
        .filter('deleted_at', 'is', null)
        .order('occurred_on', ascending: false);

    final categories = await fetchCategories();

    return MonthData(
      month: month,
      expenses: expenseRows.map((row) => Expense.fromMap(row)).toList(),
      incomes: incomeRows.map((row) => Income.fromMap(row)).toList(),
      categories: categories,
    );
  }

  /// Todos los meses con movimientos, para exportar el libro completo.
  Future<List<MonthData>> fetchAllMonths() async {
    final expenseRows = await _client
        .from('expenses')
        .select(_expenseColumns)
        .filter('deleted_at', 'is', null)
        .order('period_month');
    final incomeRows = await _client
        .from('incomes')
        .select(_incomeColumns)
        .filter('deleted_at', 'is', null)
        .order('period_month');
    final categories = await fetchCategories();

    final grouped = <String, MonthData>{};
    void ensure(String period) {
      grouped.putIfAbsent(
        period,
        () => MonthData(
          month: Formats.parsePeriod(period),
          expenses: <Expense>[],
          incomes: <Income>[],
          categories: categories,
        ),
      );
    }

    for (final row in expenseRows) {
      final period = row['period_month'] as String;
      ensure(period);
      grouped[period]!.expenses.add(Expense.fromMap(row));
    }
    for (final row in incomeRows) {
      final period = row['period_month'] as String;
      ensure(period);
      grouped[period]!.incomes.add(Income.fromMap(row));
    }

    final months = grouped.values.toList()
      ..sort((a, b) => a.month.compareTo(b.month));
    return months;
  }

  Future<List<ExportFixedTemplate>> fetchFixedTemplates() async {
    final rows = await _client
        .from('fixed_templates')
        .select('name, estimated_amount, is_external')
        .eq('is_active', true)
        .order('sort_order');
    return rows
        .map(
          (row) => ExportFixedTemplate(
            name: (row['name'] as String?) ?? 'Fijo',
            amount: (row['estimated_amount'] as num?)?.toDouble() ?? 0,
            isExternal: (row['is_external'] as bool?) ?? false,
          ),
        )
        .toList();
  }

  Future<void> addExpense({
    required DateTime period,
    required String categoryId,
    required double amount,
    String currency = 'ARS',
    DateTime? occurredOn,
    String? detail,
    String? paidBy,
    String? paymentMethodId,
    String source = 'manual',
    String? savingsMovementId,
  }) {
    return _client.from('expenses').insert({
      'period_month': '${Formats.periodKey(period)}-01',
      'occurred_on': occurredOn?.toIso8601String().substring(0, 10),
      'category_id': categoryId,
      'amount': amount,
      'currency': currency,
      'detail': _blankToNull(detail),
      'paid_by': paidBy,
      'payment_method_id': paymentMethodId,
      'source': source,
      'savings_movement_id': ?savingsMovementId,
      'created_by': currentUserId,
      'updated_by': currentUserId,
    });
  }

  Future<void> updateExpense({
    required String id,
    required String categoryId,
    required double amount,
    required String currency,
    DateTime? occurredOn,
    String? detail,
    String? paidBy,
  }) {
    return _client
        .from('expenses')
        .update({
          'category_id': categoryId,
          'amount': amount,
          'currency': currency,
          'occurred_on': occurredOn?.toIso8601String().substring(0, 10),
          'detail': _blankToNull(detail),
          'paid_by': paidBy,
          'updated_by': currentUserId,
        })
        .eq('id', id);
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
    String kind = 'normal',
  }) {
    final fields = {
      'period_month': '${Formats.periodKey(period)}-01',
      'occurred_on': occurredOn?.toIso8601String().substring(0, 10),
      'category_id': categoryId,
      'amount': amount,
      'currency': currency,
      'detail': _blankToNull(detail),
      'received_by': receivedBy,
      'updated_by': currentUserId,
    };
    final incomes = _client.from('incomes');
    if (id != null) {
      return incomes
          .update(fields)
          .eq('id', id)
          .isFilter('deleted_at', null)
          .select('id')
          .single();
    }
    return incomes.insert({
      ...fields,
      'kind': kind,
      'created_by': currentUserId,
    });
  }

  Future<void> deleteExpense(String id) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final row = await _client
        .from('expenses')
        .update({
          'deleted_at': now,
          'updated_by': currentUserId,
        })
        .eq('id', id)
        .select('savings_movement_id')
        .maybeSingle();

    final savingsId = row?['savings_movement_id'] as String?;
    if (savingsId != null) {
      await _client
          .from('savings_movements')
          .update({'deleted_at': now, 'updated_by': currentUserId})
          .eq('id', savingsId);
    }
  }

  Future<void> deleteIncome(String id) {
    return _client
        .from('incomes')
        .update({
          'deleted_at': DateTime.now().toUtc().toIso8601String(),
          'updated_by': currentUserId,
        })
        .eq('id', id)
        .isFilter('deleted_at', null)
        .select('id')
        .single();
  }

  Future<String> addCategory({
    required String kind,
    required String name,
    String? icon,
    String? color,
  }) async {
    final inserted = await _client
        .from('categories')
        .insert({
          'kind': kind,
          'name': name.trim(),
          'icon': ?icon,
          'color': ?color,
          'sort_order': 100,
          'created_by': currentUserId,
          'updated_by': currentUserId,
        })
        .select('id')
        .single();
    return inserted['id'] as String;
  }

  Future<void> updateCategory(
    String id, {
    required String name,
    String? icon,
    String? color,
  }) {
    return _client
        .from('categories')
        .update({
          'name': name.trim(),
          'icon': ?icon,
          'color': ?color,
          'updated_by': currentUserId,
        })
        .eq('id', id);
  }

  static String? _blankToNull(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}
