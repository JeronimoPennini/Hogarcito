import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/format/formats.dart';
import '../models/savings.dart';

/// Ahorros del hogar y la cotización del dólar por mes.
class SavingsRepository {
  SavingsRepository(this._client);

  final SupabaseClient _client;

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<SavingsSnapshot> fetchSnapshot() async {
    final movementRows = await _client
        .from('savings_movements')
        .select(
          'id, period_month, occurred_on, currency, instrument_category_id, '
          'amount, direction, contributor_id, notes',
        )
        .filter('deleted_at', 'is', null)
        .order('period_month', ascending: false);

    final rateRows = await _client
        .from('exchange_rates')
        .select('period_month, rate');

    final rates = <String, double>{};
    for (final row in rateRows) {
      final period = Formats.parseDate(row['period_month']);
      if (period == null) continue;
      rates[Formats.periodKey(period)] =
          (row['rate'] as num?)?.toDouble() ?? 0;
    }

    return SavingsSnapshot(
      movements: movementRows.map(SavingsMovement.fromMap).toList(),
      rates: rates,
    );
  }

  Future<String> addMovement({
    required DateTime period,
    required String currency,
    required String instrumentCategoryId,
    required double amount,
    required String direction,
    DateTime? occurredOn,
    String? contributorId,
    String? notes,
  }) async {
    final inserted = await _client
        .from('savings_movements')
        .insert({
          'period_month': '${Formats.periodKey(period)}-01',
          'occurred_on': occurredOn?.toIso8601String().substring(0, 10),
          'currency': currency,
          'instrument_category_id': instrumentCategoryId,
          'amount': amount,
          'direction': direction,
          'contributor_id': contributorId,
          'notes': _blankToNull(notes),
          'created_by': currentUserId,
          'updated_by': currentUserId,
        })
        .select('id')
        .single();
    return inserted['id'] as String;
  }

  Future<void> deleteMovement(String id) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _client
        .from('savings_movements')
        .update({'deleted_at': now, 'updated_by': currentUserId})
        .eq('id', id);

    await _client
        .from('expenses')
        .update({'deleted_at': now, 'updated_by': currentUserId})
        .eq('savings_movement_id', id)
        .filter('deleted_at', 'is', null);
  }

  /// Guarda la cotización del mes. Con `rate` nulo la borra.
  Future<void> setRate(DateTime month, double? rate) async {
    final period = '${Formats.periodKey(month)}-01';
    if (rate == null || rate <= 0) {
      await _client
          .from('exchange_rates')
          .delete()
          .eq('period_month', period);
      return;
    }
    await _client.from('exchange_rates').upsert(
      {
        'period_month': period,
        'rate': rate,
        'updated_by': currentUserId,
      },
      onConflict: 'household_id,period_month',
    );
  }

  static String? _blankToNull(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}
