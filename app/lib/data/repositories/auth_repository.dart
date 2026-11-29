import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/household.dart';
import '../models/profile.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  Session? get currentSession => _auth.currentSession;

  User? get currentUser => _auth.currentUser;

  Stream<AuthState> get onAuthStateChange => _auth.onAuthStateChange;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithPassword(email: email.trim(), password: password);
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String displayName,
  }) {
    return _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'display_name': displayName.trim()},
    );
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> resetPasswordForEmail(String email) {
    final redirectTo = kIsWeb
        ? Uri.base.resolve('reset-password').toString()
        : null;
    return _auth.resetPasswordForEmail(email.trim(), redirectTo: redirectTo);
  }

  Future<UserResponse> updatePassword(String newPassword) {
    return _auth.updateUser(UserAttributes(password: newPassword.trim()));
  }

  Future<Profile?> fetchProfile() async {
    final user = currentUser;
    if (user == null) return null;
    final row = await _client
        .from('profiles')
        .select('id, household_id, display_name')
        .eq('id', user.id)
        .maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  Future<Household?> fetchHousehold() async {
    final row = await _client
        .from('households')
        .select('id, name, invite_code, stamp_tax_rate')
        .maybeSingle();
    return row == null ? null : Household.fromMap(row);
  }

  Future<void> createHousehold({
    required String displayName,
    required String householdName,
  }) async {
    await _client.rpc(
      'create_household',
      params: {
        'p_display_name': displayName.trim(),
        'p_household_name': householdName.trim(),
      },
    );
  }

  Future<void> joinHousehold({
    required String inviteCode,
    required String displayName,
  }) async {
    await _client.rpc(
      'join_household',
      params: {
        'p_invite_code': inviteCode.trim().toUpperCase(),
        'p_display_name': displayName.trim(),
      },
    );
  }

  /// Mensaje en español para los errores más comunes de Supabase Auth.
  static String friendlyError(Object error) {
    if (error is AuthException) {
      final code = error.code ?? '';
      final message = error.message.toLowerCase();
      if (code == 'invalid_credentials' ||
          message.contains('invalid login credentials')) {
        return 'Email o contraseña incorrectos.';
      }
      if (code == 'email_not_confirmed' ||
          message.contains('email not confirmed')) {
        return 'Todavía no confirmaste tu email.';
      }
      if (code == 'user_already_exists' ||
          message.contains('already registered')) {
        return 'Ya existe una cuenta con ese email.';
      }
      if (code == 'weak_password' || message.contains('password')) {
        return 'La contraseña tiene que tener al menos 6 caracteres.';
      }
      return error.message;
    }
    if (error is PostgrestException) {
      return error.message;
    }
    return 'Algo salió mal. Probá de nuevo.';
  }
}
