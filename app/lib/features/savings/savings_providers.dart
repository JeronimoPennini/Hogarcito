import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/savings.dart';
import '../../data/repositories/savings_repository.dart';
import '../auth/auth_providers.dart';

final savingsRepositoryProvider = Provider<SavingsRepository>((ref) {
  return SavingsRepository(ref.watch(supabaseProvider));
});

/// Ahorros y cotizaciones del hogar.
final savingsSnapshotProvider = FutureProvider<SavingsSnapshot>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(savingsRepositoryProvider).fetchSnapshot();
});

class SavingsActions {
  SavingsActions(this._ref);

  final Ref _ref;

  SavingsRepository get _repo => _ref.read(savingsRepositoryProvider);

  Future<void> addMovement({
    required DateTime period,
    required String currency,
    required String instrumentCategoryId,
    required double amount,
    required String direction,
    DateTime? occurredOn,
    String? contributorId,
    String? notes,
  }) async {
    await _repo.addMovement(
      period: period,
      currency: currency,
      instrumentCategoryId: instrumentCategoryId,
      amount: amount,
      direction: direction,
      occurredOn: occurredOn,
      contributorId: contributorId,
      notes: notes,
    );
    _ref.invalidate(savingsSnapshotProvider);
  }

  Future<void> deleteMovement(String id) async {
    await _repo.deleteMovement(id);
    _ref.invalidate(savingsSnapshotProvider);
  }

  Future<void> setRate(DateTime month, double? rate) async {
    await _repo.setRate(month, rate);
    _ref.invalidate(savingsSnapshotProvider);
  }
}

final savingsActionsProvider = Provider<SavingsActions>((ref) {
  return SavingsActions(ref);
});
