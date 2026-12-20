import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/shopping.dart';

/// Lista de compras compartida del hogar en Supabase.
class ShoppingRepository {
  ShoppingRepository(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, name, bought, created_at, created_by, updated_by';

  String? get currentUserId => _client.auth.currentUser?.id;

  Future<List<ShoppingItem>> fetchItems() async {
    final rows = await _client
        .from('shopping_items')
        .select(_columns)
        .order('bought', ascending: true)
        .order('created_at', ascending: false);
    return rows.map(ShoppingItem.fromMap).toList();
  }

  Future<void> addItem(String name) {
    return _client.from('shopping_items').insert({
      'name': name.trim(),
      'bought': false,
      'created_by': currentUserId,
      'updated_by': currentUserId,
    });
  }

  Future<void> toggleBought(String id, bool bought) {
    return _client
        .from('shopping_items')
        .update({'bought': bought, 'updated_by': currentUserId})
        .eq('id', id);
  }

  Future<void> renameItem(String id, String name) {
    return _client
        .from('shopping_items')
        .update({'name': name.trim(), 'updated_by': currentUserId})
        .eq('id', id);
  }

  Future<void> deleteItem(String id) {
    return _client.from('shopping_items').delete().eq('id', id);
  }

  Future<void> clearBought() {
    return _client.from('shopping_items').delete().eq('bought', true);
  }
}
