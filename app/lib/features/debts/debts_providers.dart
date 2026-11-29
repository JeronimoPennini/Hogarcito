import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/debts.dart';
import '../../data/repositories/debts_repository.dart';
import '../auth/auth_providers.dart';

final debtsRepositoryProvider = Provider<DebtsRepository>((ref) {
  return DebtsRepository(ref.watch(supabaseProvider));
});

/// Deudas activas con sus cuotas.
final debtsSnapshotProvider = FutureProvider<DebtsSnapshot>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(debtsRepositoryProvider).fetchSnapshot();
});

class DebtActions {
  DebtActions(this._ref);

  final Ref _ref;

  DebtsRepository get _repo => _ref.read(debtsRepositoryProvider);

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
    await _repo.addDebt(
      name: name,
      originalAmount: originalAmount,
      currency: currency,
      installments: installments,
      firstPeriod: firstPeriod,
      categoryId: categoryId,
      creditor: creditor,
      notes: notes,
    );
    _ref.invalidate(debtsSnapshotProvider);
  }

  Future<void> deleteDebt(String id) async {
    await _repo.deleteDebt(id);
    _ref.invalidate(debtsSnapshotProvider);
  }

  Future<void> payInstallment(DebtInstallment installment) async {
    await _repo.payInstallment(installment);
    _ref.invalidate(debtsSnapshotProvider);
  }

  Future<void> undoInstallment(DebtInstallment installment) async {
    await _repo.undoInstallment(installment);
    _ref.invalidate(debtsSnapshotProvider);
  }
}

final debtActionsProvider = Provider<DebtActions>((ref) {
  return DebtActions(ref);
});
