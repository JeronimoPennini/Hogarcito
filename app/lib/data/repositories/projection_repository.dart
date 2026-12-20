import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/format/formats.dart';
import '../models/projection.dart';

/// Arma la proyección del mes siguiente con datos reales del hogar:
/// fijos de las plantillas, cuotas de tarjeta y promedio variable de 3 meses.
class ProjectionRepository {
  ProjectionRepository(this._client);

  final SupabaseClient _client;

  static const _stampRate = 0.012;
  static const _window = 3;

  Future<ProjectionData> fetchProjection(DateTime month) async {
    final next = Formats.addMonths(month, 1);
    final nextPeriod = '${Formats.periodKey(next)}-01';
    final periods = [
      for (var offset = 0; offset < _window; offset++)
        '${Formats.periodKey(Formats.addMonths(month, -offset))}-01',
    ];

    final fixedRows = await _client
        .from('fixed_templates')
        .select('name, estimated_amount, category_id, is_external')
        .eq('is_active', true)
        .eq('is_external', false)
        .order('sort_order');

    final cardRows = await _client
        .from('card_installments')
        .select('amount')
        .eq('period_month', nextPeriod);

    final categoryRows = await _client
        .from('categories')
        .select('id, name')
        .eq('kind', 'expense');

    final expenseRows = await _client
        .from('expenses')
        .select('category_id, amount, period_month')
        .inFilter('period_month', periods)
        .eq('currency', 'ARS')
        .filter('deleted_at', 'is', null);

    final incomeRows = await _client
        .from('incomes')
        .select('amount, period_month')
        .inFilter('period_month', periods)
        .eq('currency', 'ARS')
        .eq('kind', 'normal')
        .filter('deleted_at', 'is', null);

    final setting = await _client
        .from('projection_settings')
        .select('amount')
        .eq('period_month', nextPeriod)
        .eq('key', 'income')
        .maybeSingle();

    final fixedLines = <ProjectionLine>[
      for (final row in fixedRows)
        ProjectionLine(
          name: (row['name'] as String?) ?? 'Fijo',
          amount: (row['estimated_amount'] as num?)?.toDouble() ?? 0,
        ),
    ];

    final fixedCategoryIds = <String>{
      for (final row in fixedRows)
        if (row['category_id'] is String) row['category_id'] as String,
    };

    final categoryNames = <String, String>{
      for (final row in categoryRows)
        row['id'] as String: (row['name'] as String?) ?? 'Sin categoría',
    };
    final excludedIds = <String>{
      ...fixedCategoryIds,
      for (final entry in categoryNames.entries)
        if (entry.value == 'Tarjeta' || entry.value == 'Ahorros') entry.key,
    };

    final variableTotals = <String, double>{};
    final variableMonths = <String>{};
    for (final row in expenseRows) {
      final categoryId = row['category_id'] as String?;
      if (categoryId == null || excludedIds.contains(categoryId)) continue;
      final periodMonth = row['period_month'] as String?;
      if (periodMonth != null) variableMonths.add(periodMonth);
      variableTotals[categoryId] =
          (variableTotals[categoryId] ?? 0) +
          ((row['amount'] as num?)?.toDouble() ?? 0);
    }
    final expenseDivisor = variableMonths.isEmpty ? 1 : variableMonths.length;

    final variableLines = variableTotals.entries
        .map(
          (entry) => ProjectionLine(
            name: categoryNames[entry.key] ?? 'Sin categoría',
            amount: entry.value / expenseDivisor,
          ),
        )
        .where((line) => line.amount > 0)
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final cardSubtotal = cardRows.fold(
      0.0,
      (sum, row) => sum + ((row['amount'] as num?)?.toDouble() ?? 0),
    );

    final incomeMonths = <String>{
      for (final row in incomeRows)
        if (row['period_month'] is String) row['period_month'] as String,
    };
    final incomeDivisor = incomeMonths.isEmpty ? 1 : incomeMonths.length;
    final incomeAverage = incomeRows.isEmpty
        ? 0.0
        : incomeRows.fold(
                0.0,
                (sum, row) => sum + ((row['amount'] as num?)?.toDouble() ?? 0),
              ) /
            incomeDivisor;

    final manualIncome = (setting?['amount'] as num?)?.toDouble();

    return ProjectionData(
      month: next,
      fixedLines: fixedLines,
      cardSubtotal: cardSubtotal,
      cardStampTax: _round2(cardSubtotal * _stampRate),
      variableLines: variableLines,
      incomeExpected: manualIncome ?? incomeAverage,
      incomeIsEstimate: manualIncome == null,
    );
  }

  /// `amount == null` borra el valor a mano y vuelve al promedio.
  Future<void> setExpectedIncome(DateTime projectionMonth, double? amount) {
    final period = '${Formats.periodKey(projectionMonth)}-01';
    if (amount == null) {
      return _client
          .from('projection_settings')
          .delete()
          .eq('period_month', period)
          .eq('key', 'income');
    }
    return _client.from('projection_settings').upsert(
      {
        'period_month': period,
        'key': 'income',
        'amount': amount,
        'updated_by': _client.auth.currentUser?.id,
      },
      onConflict: 'household_id,period_month,key',
    );
  }

  static double _round2(double value) => (value * 100).roundToDouble() / 100;
}
