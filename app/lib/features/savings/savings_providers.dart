import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/savings.dart';
import '../../data/repositories/savings_repository.dart';
import '../auth/auth_providers.dart';
import '../finance/finance_providers.dart';
import '../projection/projection_providers.dart';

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
    final today = DateTime.now();
    final effectiveDate = occurredOn ??
        ((today.year == period.year && today.month == period.month)
            ? DateTime(today.year, today.month, today.day)
            : period);

    final movementId = await _repo.addMovement(
      period: period,
      currency: currency,
      instrumentCategoryId: instrumentCategoryId,
      amount: amount,
      direction: direction,
      occurredOn: effectiveDate,
      contributorId: contributorId,
      notes: notes,
    );

    if (direction == 'in') {
      final categories = await _ref.read(categoriesProvider.future);
      String? savingsCategoryId;
      String? instrumentName;

      for (final category in categories) {
        if (category.id == instrumentCategoryId) {
          instrumentName = category.name;
        }
        if (category.kind == 'expense' &&
            category.name.trim().toLowerCase() == 'ahorros') {
          savingsCategoryId = category.id;
        }
      }

      if (savingsCategoryId == null) {
        savingsCategoryId = await _ref
            .read(financeRepositoryProvider)
            .addCategory(kind: 'expense', name: 'Ahorros');
        _ref.invalidate(categoriesProvider);
      }

      final trimmedNotes = notes?.trim();
      final detail = [
        instrumentName ?? 'Ahorro',
        if (trimmedNotes != null && trimmedNotes.isNotEmpty) trimmedNotes,
      ].join(' · ');

      await _ref.read(financeRepositoryProvider).addExpense(
        period: period,
        categoryId: savingsCategoryId,
        amount: amount,
        currency: currency,
        occurredOn: effectiveDate,
        detail: detail,
        paidBy: contributorId,
        source: 'savings',
        savingsMovementId: movementId,
      );
    }

    _ref.invalidate(savingsSnapshotProvider);
    _ref.invalidate(monthDataProvider);
    _ref.invalidate(projectionProvider);
  }

  Future<void> deleteMovement(String id) async {
    await _repo.deleteMovement(id);
    _ref.invalidate(savingsSnapshotProvider);
    _ref.invalidate(monthDataProvider);
    _ref.invalidate(projectionProvider);
  }

  Future<void> setRate(DateTime month, double? rate) async {
    await _repo.setRate(month, rate);
    _ref.invalidate(savingsSnapshotProvider);
  }
}

final savingsActionsProvider = Provider<SavingsActions>((ref) {
  return SavingsActions(ref);
});
