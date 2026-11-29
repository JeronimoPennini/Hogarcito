import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/format/formats.dart';
import '../models/card.dart';

/// Acceso a las compras con tarjeta, sus cuotas y los resúmenes.
class CardRepository {
  CardRepository(this._client);

  final SupabaseClient _client;

  String? get currentUserId => _client.auth.currentUser?.id;

  static const _purchaseColumns =
      'id, product, category_id, total_amount, installments, first_period, notes';
  static const _statementColumns =
      'id, period_month, other_charges, stamp_tax_rate, paid_amount, paid_on';

  Future<CardSnapshot> fetchSnapshot() async {
    final purchaseRows = await _client
        .from('card_purchases')
        .select(_purchaseColumns)
        .eq('is_active', true)
        .order('first_period');

    final installmentRows = await _client
        .from('card_installments')
        .select('purchase_id, period_month, amount')
        .order('period_month');

    final statementRows = await _client
        .from('card_statements')
        .select(_statementColumns)
        .order('period_month');

    final paymentRows = await _client
        .from('expenses')
        .select('id, amount, source, card_statement_id')
        .not('card_statement_id', 'is', null)
        .filter('deleted_at', 'is', null);

    final installmentsByPurchase = <String, List<CardInstallment>>{};
    for (final row in installmentRows) {
      final installment = CardInstallment.fromMap(row);
      installmentsByPurchase
          .putIfAbsent(installment.purchaseId, () => <CardInstallment>[])
          .add(installment);
    }
    for (final rows in installmentsByPurchase.values) {
      rows.sort((a, b) => a.period.compareTo(b.period));
    }

    final purchases = purchaseRows
        .map(
          (row) => CardPurchase.fromMap(
            row,
            installmentsByPurchase[row['id']] ?? const <CardInstallment>[],
          ),
        )
        .toList();

    final statements = <String, CardStatement>{};
    for (final row in statementRows) {
      final statement = CardStatement.fromMap(row);
      statements[Formats.periodKey(statement.period)] = statement;
    }

    final payments = <String, CardPayment>{};
    for (final row in paymentRows) {
      final statementId = row['card_statement_id'] as String?;
      if (statementId == null) continue;
      payments[statementId] = CardPayment.fromMap(row);
    }

    return CardSnapshot(
      purchases: purchases,
      statements: statements,
      payments: payments,
    );
  }

  Future<void> addPurchase({
    required String product,
    required double total,
    required int installments,
    required DateTime firstPeriod,
    String? notes,
  }) async {
    final inserted = await _client
        .from('card_purchases')
        .insert({
          'product': product.trim(),
          'total_amount': total,
          'installments': installments,
          'first_period': '${Formats.periodKey(firstPeriod)}-01',
          'source': 'manual',
          'notes': _blankToNull(notes),
          'created_by': currentUserId,
          'updated_by': currentUserId,
        })
        .select('id')
        .single();

    final amounts = splitInstallments(total, installments);
    await _client.from('card_installments').insert([
      for (var index = 0; index < installments; index++)
        {
          'purchase_id': inserted['id'],
          'period_month':
              '${Formats.periodKey(Formats.addMonths(firstPeriod, index))}-01',
          'amount': amounts[index],
        },
    ]);
  }

  Future<void> deletePurchase(String id) {
    return _client
        .from('card_purchases')
        .update({'is_active': false, 'updated_by': currentUserId})
        .eq('id', id);
  }

  /// Registra el pago del resumen: un único gasto en la categoría Tarjeta.
  Future<void> payStatement({
    required CardMonthSummary summary,
    required String categoryId,
  }) async {
    final period = '${Formats.periodKey(summary.month)}-01';
    final today = DateTime.now();
    final todayIso = today.toIso8601String().substring(0, 10);

    final existingStatement = await _client
        .from('card_statements')
        .select('id')
        .eq('period_month', period)
        .maybeSingle();

    String statementId;
    if (existingStatement == null) {
      final inserted = await _client
          .from('card_statements')
          .insert({
            'period_month': period,
            'other_charges': summary.otherCharges,
            'stamp_tax_rate': summary.stampRate,
            'paid_amount': summary.total,
            'paid_on': todayIso,
          })
          .select('id')
          .single();
      statementId = inserted['id'] as String;
    } else {
      statementId = existingStatement['id'] as String;
      await _client.from('card_statements').update({
        'paid_amount': summary.total,
        'paid_on': todayIso,
      }).eq('id', statementId);
    }

    final existingExpense = await _client
        .from('expenses')
        .select('id')
        .eq('card_statement_id', statementId)
        .maybeSingle();

    final payload = {
      'period_month': period,
      'occurred_on': todayIso,
      'category_id': categoryId,
      'detail': 'Resumen tarjeta ${Formats.month(summary.month)}',
      'amount': summary.total,
      'currency': 'ARS',
      'source': 'card_payment',
      'card_statement_id': statementId,
      'deleted_at': null,
      'updated_by': currentUserId,
    };

    if (existingExpense == null) {
      await _client.from('expenses').insert({
        ...payload,
        'created_by': currentUserId,
      });
    } else {
      await _client
          .from('expenses')
          .update(payload)
          .eq('id', existingExpense['id']);
    }
  }

  /// Deshace el pago hecho desde la app (no toca pagos históricos).
  Future<void> undoStatement(DateTime month) async {
    final period = '${Formats.periodKey(month)}-01';
    final statement = await _client
        .from('card_statements')
        .select('id')
        .eq('period_month', period)
        .maybeSingle();
    if (statement == null) return;

    final statementId = statement['id'] as String;
    final expense = await _client
        .from('expenses')
        .select('id, source')
        .eq('card_statement_id', statementId)
        .maybeSingle();

    if (expense != null && expense['source'] == 'card_payment') {
      await _client.from('expenses').update({
        'deleted_at': DateTime.now().toUtc().toIso8601String(),
        'updated_by': currentUserId,
      }).eq('id', expense['id']);
    }

    await _client.from('card_statements').update({
      'paid_amount': null,
      'paid_on': null,
    }).eq('id', statementId);
  }

  static String? _blankToNull(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}
