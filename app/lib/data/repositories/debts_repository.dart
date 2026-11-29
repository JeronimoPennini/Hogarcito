import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/format/formats.dart';
import '../models/card.dart' show splitInstallments;
import '../models/debts.dart';

/// Deudas del hogar y su plan de cuotas.
class DebtsRepository {
  DebtsRepository(this._client);

  final SupabaseClient _client;

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<DebtsSnapshot> fetchSnapshot() async {
    final debtRows = await _client
        .from('debts')
        .select(
          'id, name, currency, original_amount, category_id, creditor, notes',
        )
        .eq('is_active', true)
        .order('created_at');

    final installmentRows = await _client
        .from('debt_installments')
        .select(
          'id, debt_id, period_month, amount, paid_amount, paid_on, paid_by, '
          'notes',
        )
        .order('period_month');

    final byDebt = <String, List<DebtInstallment>>{};
    for (final row in installmentRows) {
      final installment = DebtInstallment.fromMap(row);
      byDebt
          .putIfAbsent(installment.debtId, () => <DebtInstallment>[])
          .add(installment);
    }

    return DebtsSnapshot(
      debts: debtRows
          .map(
            (row) => Debt.fromMap(
              row,
              installments: byDebt[row['id']] ?? const <DebtInstallment>[],
            ),
          )
          .toList(),
    );
  }

  Future<void> addDebt({
    required String name,
    required double originalAmount,
    required String currency,
    required int installments,
    required DateTime firstPeriod,
    String? categoryId,
    String? creditor,
    String? notes,
  }) async {
    final inserted = await _client
        .from('debts')
        .insert({
          'name': name.trim(),
          'original_amount': originalAmount,
          'currency': currency,
          'category_id': categoryId,
          'creditor': _blankToNull(creditor),
          'start_period': '${Formats.periodKey(firstPeriod)}-01',
          'notes': _blankToNull(notes),
          'created_by': currentUserId,
          'updated_by': currentUserId,
        })
        .select('id')
        .single();

    final amounts = splitInstallments(originalAmount, installments);
    await _client.from('debt_installments').insert([
      for (var index = 0; index < installments; index++)
        {
          'debt_id': inserted['id'],
          'period_month':
              '${Formats.periodKey(Formats.addMonths(firstPeriod, index))}-01',
          'amount': amounts[index],
        },
    ]);
  }

  Future<void> deleteDebt(String id) {
    return _client
        .from('debts')
        .update({
          'is_active': false,
          'updated_by': currentUserId,
        })
        .eq('id', id);
  }

  /// Marca una cuota como pagada. No crea un gasto: el gasto del mes se carga
  /// aparte para no contarlo dos veces.
  Future<void> payInstallment(DebtInstallment installment) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return _client.from('debt_installments').update({
      'paid_amount': installment.amount,
      'paid_on': today,
      'paid_by': currentUserId,
    }).eq('id', installment.id);
  }

  Future<void> undoInstallment(DebtInstallment installment) {
    return _client.from('debt_installments').update({
      'paid_amount': 0,
      'paid_on': null,
      'paid_by': null,
    }).eq('id', installment.id);
  }

  static String? _blankToNull(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}
