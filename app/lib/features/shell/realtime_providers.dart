import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_providers.dart';
import '../card/card_providers.dart';
import '../checkpoint/checkpoint_providers.dart';
import '../debts/debts_providers.dart';
import '../finance/finance_providers.dart';
import '../projection/projection_providers.dart';
import '../savings/savings_providers.dart';
import '../shopping/shopping_providers.dart';

/// Escucha los cambios del hogar en Supabase y refresca lo que está en
/// pantalla, para que los dos vean lo mismo sin recargar.
final realtimeSyncProvider = Provider<void>((ref) {
  final client = ref.watch(supabaseProvider);
  final session =
      ref.watch(authStateProvider).asData?.value.session ??
      client.auth.currentSession;
  if (session == null) return;

  void refreshMonth(PostgresChangePayload _) {
    ref.invalidate(monthDataProvider);
    ref.invalidate(projectionProvider);
  }

  void refreshCard(PostgresChangePayload _) {
    ref.invalidate(cardSnapshotProvider);
    ref.invalidate(monthDataProvider);
    ref.invalidate(projectionProvider);
  }

  void refreshSavings(PostgresChangePayload _) {
    ref.invalidate(savingsSnapshotProvider);
    ref.invalidate(monthDataProvider);
  }

  void refreshDebts(PostgresChangePayload _) {
    ref.invalidate(debtsSnapshotProvider);
  }

  void refreshCheckPoint(PostgresChangePayload _) {
    ref.invalidate(checkPointProvider);
  }

  void refreshCategories(PostgresChangePayload _) {
    ref.invalidate(categoriesProvider);
    ref.invalidate(monthDataProvider);
    ref.invalidate(projectionProvider);
  }

  void refreshProjection(PostgresChangePayload _) {
    ref.invalidate(projectionProvider);
  }

  void refreshShopping(PostgresChangePayload _) {
    ref.invalidate(shoppingItemsProvider);
  }

  final channel = client.channel('hogar-sync');
  void listen(String table, void Function(PostgresChangePayload) callback) {
    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      callback: callback,
    );
  }

  listen('expenses', refreshMonth);
  listen('incomes', refreshMonth);
  listen('categories', refreshCategories);
  listen('card_purchases', refreshCard);
  listen('card_installments', refreshCard);
  listen('card_statements', refreshCard);
  listen('savings_movements', refreshSavings);
  listen('exchange_rates', refreshSavings);
  listen('debts', refreshDebts);
  listen('debt_installments', refreshDebts);
  listen('account_balances', refreshCheckPoint);
  listen('accounts', refreshCheckPoint);
  listen('fixed_templates', refreshProjection);
  listen('projection_settings', refreshProjection);
  listen('shopping_items', refreshShopping);

  channel.subscribe();
  ref.onDispose(() => client.removeChannel(channel));
});
