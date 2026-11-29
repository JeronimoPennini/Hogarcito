import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/household.dart';
import '../../data/models/profile.dart';
import '../../data/repositories/auth_repository.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseProvider));
});

/// Se emite en cada login, logout o refresco de token.
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).onAuthStateChange;
});

/// Perfil del usuario logueado. Se refresca cuando cambia la sesión.
final profileProvider = FutureProvider<Profile?>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(authRepositoryProvider).fetchProfile();
});

final householdProvider = FutureProvider<Household?>((ref) async {
  ref.watch(authStateProvider);
  final profile = await ref.watch(profileProvider.future);
  if (profile == null || !profile.hasHousehold) return null;
  return ref.watch(authRepositoryProvider).fetchHousehold();
});

/// Nombres de los integrantes para mostrar "pagó".
final membersProvider = FutureProvider<List<Profile>>((ref) async {
  ref.watch(authStateProvider);
  final profile = await ref.watch(profileProvider.future);
  if (profile == null || !profile.hasHousehold) return const [];
  final rows = await ref
      .watch(supabaseProvider)
      .from('profiles')
      .select('id, household_id, display_name')
      .order('created_at');
  return rows.map(Profile.fromMap).toList();
});
