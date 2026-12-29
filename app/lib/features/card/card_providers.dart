import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/card.dart';
import '../../data/repositories/card_repository.dart';
import '../auth/auth_providers.dart';
import '../finance/finance_providers.dart';

final cardRepositoryProvider = Provider<CardRepository>((ref) {
  return CardRepository(ref.watch(supabaseProvider));
});

/// Compras, cuotas, resúmenes y pagos del hogar.
final cardSnapshotProvider = FutureProvider<CardSnapshot>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(cardRepositoryProvider).fetchSnapshot();
});

class CardActions {
  CardActions(this._ref);

  final Ref _ref;

  CardRepository get _repo => _ref.read(cardRepositoryProvider);

  Future<void> addPurchase({
    required String product,
    required double total,
    required int installments,
    required DateTime firstPeriod,
    String? notes,
  }) async {
    await _repo.addPurchase(
      product: product,
      total: total,
      installments: installments,
      firstPeriod: firstPeriod,
      notes: notes,
    );
    _ref.invalidate(cardSnapshotProvider);
  }

  Future<void> deletePurchase(String id) async {
    await _repo.deletePurchase(id);
    _ref.invalidate(cardSnapshotProvider);
  }

  Future<void> payStatement(DateTime month) async {
    final snapshot = await _ref.read(cardSnapshotProvider.future);
    final summary = snapshot.summaryFor(month);
    final categories = await _ref.read(categoriesProvider.future);
    final category = categories.where(
      (item) =>
          item.kind == 'expense' &&
          item.name.trim().toLowerCase() == 'tarjeta',
    );
    final categoryId = category.isNotEmpty
        ? category.first.id
        : await _ref
            .read(financeRepositoryProvider)
            .addCategory(kind: 'expense', name: 'Tarjeta');
    if (category.isEmpty) {
      _ref.invalidate(categoriesProvider);
    }

    await _repo.payStatement(
      summary: summary,
      categoryId: categoryId,
    );
    _ref.invalidate(cardSnapshotProvider);
    _ref.invalidate(monthDataProvider);
  }

  Future<void> undoStatement(DateTime month) async {
    await _repo.undoStatement(month);
    _ref.invalidate(cardSnapshotProvider);
    _ref.invalidate(monthDataProvider);
  }
}

final cardActionsProvider = Provider<CardActions>((ref) {
  return CardActions(ref);
});
