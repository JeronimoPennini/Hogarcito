import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/checkpoint.dart';
import '../../data/repositories/checkpoint_repository.dart';
import '../auth/auth_providers.dart';
import '../finance/finance_providers.dart';

final checkPointRepositoryProvider = Provider<CheckPointRepository>((ref) {
  return CheckPointRepository(ref.watch(supabaseProvider));
});

/// Saldos reales del mes seleccionado.
final checkPointProvider = FutureProvider<CheckPoint>((ref) async {
  ref.watch(authStateProvider);
  final month = ref.watch(selectedMonthProvider);
  return ref.watch(checkPointRepositoryProvider).fetch(month);
});

class CheckPointActions {
  CheckPointActions(this._ref);

  final Ref _ref;

  Future<void> saveBalance({
    required String accountId,
    required DateTime month,
    required double? balance,
  }) async {
    await _ref
        .read(checkPointRepositoryProvider)
        .saveBalance(accountId: accountId, month: month, balance: balance);
    _ref.invalidate(checkPointProvider);
  }
}

final checkPointActionsProvider = Provider<CheckPointActions>((ref) {
  return CheckPointActions(ref);
});
