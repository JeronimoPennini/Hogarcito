import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formats.dart';
import '../../data/models/projection.dart';
import '../../data/repositories/projection_repository.dart';
import '../auth/auth_providers.dart';

final projectionRepositoryProvider = Provider<ProjectionRepository>((ref) {
  return ProjectionRepository(ref.watch(supabaseProvider));
});

final projectionProvider =
    FutureProvider.family<ProjectionData, String>((ref, monthKey) async {
  ref.watch(authStateProvider);
  final month = Formats.parsePeriod(monthKey);
  return ref.watch(projectionRepositoryProvider).fetchProjection(month);
});

class ProjectionActions {
  ProjectionActions(this._ref);

  final Ref _ref;

  /// `null` vuelve al promedio calculado.
  Future<void> setExpectedIncome(
    DateTime projectionMonth,
    double? amount,
  ) async {
    await _ref
        .read(projectionRepositoryProvider)
        .setExpectedIncome(projectionMonth, amount);
    _ref.invalidate(projectionProvider);
  }
}

final projectionActionsProvider = Provider<ProjectionActions>((ref) {
  return ProjectionActions(ref);
});
