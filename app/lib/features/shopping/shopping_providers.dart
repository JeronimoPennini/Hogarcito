import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/shopping.dart';
import '../../data/repositories/shopping_repository.dart';
import '../auth/auth_providers.dart';

final shoppingRepositoryProvider = Provider<ShoppingRepository>((ref) {
  return ShoppingRepository(ref.watch(supabaseProvider));
});

/// Lista de compras compartida del hogar.
final shoppingItemsProvider = FutureProvider<List<ShoppingItem>>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(shoppingRepositoryProvider).fetchItems();
});

class ShoppingActions {
  ShoppingActions(this._ref);

  final Ref _ref;

  ShoppingRepository get _repo => _ref.read(shoppingRepositoryProvider);

  Future<void> add(String name) async {
    await _repo.addItem(name);
    _ref.invalidate(shoppingItemsProvider);
  }

  Future<void> toggle(String id, bool bought) async {
    await _repo.toggleBought(id, bought);
    _ref.invalidate(shoppingItemsProvider);
  }

  Future<void> rename(String id, String name) async {
    await _repo.renameItem(id, name);
    _ref.invalidate(shoppingItemsProvider);
  }

  Future<void> delete(String id) async {
    await _repo.deleteItem(id);
    _ref.invalidate(shoppingItemsProvider);
  }

  Future<void> clearBought() async {
    await _repo.clearBought();
    _ref.invalidate(shoppingItemsProvider);
  }
}

final shoppingActionsProvider = Provider<ShoppingActions>((ref) {
  return ShoppingActions(ref);
});
