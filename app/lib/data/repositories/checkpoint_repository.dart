import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/checkpoint.dart';

/// Saldos reales por cuenta y mes: la foto del Check Point.
class CheckPointRepository {
  CheckPointRepository(this._client);

  final SupabaseClient _client;

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<CheckPoint> fetch(DateTime month) async {
    final period = CheckPoint.periodOf(month);
    final accountRows = await _client
        .from('accounts')
        .select('id, owner_label, name, sort_order')
        .eq('is_active', true)
        .order('sort_order');

    final balanceRows = await _client
        .from('account_balances')
        .select('account_id, balance')
        .eq('period_month', period);

    final balances = <String, double>{};
    for (final row in balanceRows) {
      final accountId = row['account_id'] as String?;
      if (accountId == null) continue;
      balances[accountId] = (row['balance'] as num?)?.toDouble() ?? 0;
    }

    return CheckPoint(
      month: month,
      accounts: accountRows.map(Account.fromMap).toList(),
      balances: balances,
    );
  }

  /// Guarda el saldo de una cuenta. Con `balance` nulo lo deja sin cargar.
  Future<void> saveBalance({
    required String accountId,
    required DateTime month,
    required double? balance,
  }) async {
    final period = CheckPoint.periodOf(month);
    if (balance == null) {
      await _client
          .from('account_balances')
          .delete()
          .eq('account_id', accountId)
          .eq('period_month', period);
      return;
    }
    await _client.from('account_balances').upsert(
      {
        'account_id': accountId,
        'period_month': period,
        'balance': balance,
        'updated_by': currentUserId,
      },
      onConflict: 'account_id,period_month',
    );
  }
}
