import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ui.dart';
import '../../data/export/workbook_builder.dart';
import '../../data/export/workbook_saver.dart';
import '../../data/repositories/auth_repository.dart';
import '../auth/auth_providers.dart';
import '../finance/finance_providers.dart';

class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  bool _exporting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final repository = ref.read(financeRepositoryProvider);
      final months = await repository.fetchAllMonths();
      if (months.isEmpty) {
        _message('Todavía no hay movimientos para exportar.');
        return;
      }
      final fixedTemplates = await repository.fetchFixedTemplates();
      final household = ref.read(householdProvider).asData?.value;
      final bytes = WorkbookBuilder.build(
        householdName: household?.name ?? 'Hogarcito',
        months: months,
        fixedTemplates: fixedTemplates,
      );
      final fileName = exportFileName(months.last.month);
      await saveWorkbook(
        bytes: bytes,
        fileName: fileName,
        subject: 'Hogarcito · ${household?.name ?? 'Hogarcito'}',
        text: 'Planilla de Hogarcito generada desde la app.',
      );
      if (kIsWeb) {
        _message('Descargando $fileName');
      }
    } catch (error) {
      _message('No se pudo exportar. Probá de nuevo en un rato.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copyCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Código copiado')));
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Vas a poder volver a entrar con tu email y contraseña.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  Future<void> _changePassword(BuildContext context) async {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        bool saving = false;
        bool obscure = true;
        String? error;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.ivory,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: AppColors.hairline,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Cambiar contraseña',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Cerrar',
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Elegí tu nueva contraseña. Debe tener al menos 6 caracteres.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: passwordController,
                        obscureText: obscure,
                        decoration: InputDecoration(
                          labelText: 'Nueva contraseña',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setSheetState(() => obscure = !obscure),
                            icon: Icon(
                              obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if ((value ?? '').length < 6) {
                            return 'Al menos 6 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirmController,
                        obscureText: obscure,
                        decoration: const InputDecoration(
                          labelText: 'Confirmar nueva contraseña',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (value) {
                          if (value != passwordController.text) {
                            return 'Las contraseñas no coinciden';
                          }
                          return null;
                        },
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          error!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.burntPeach,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: saving
                            ? null
                            : () async {
                                if (!(formKey.currentState?.validate() ??
                                    false)) {
                                  return;
                                }
                                setSheetState(() {
                                  saving = true;
                                  error = null;
                                });
                                try {
                                  await ref
                                      .read(authRepositoryProvider)
                                      .updatePassword(
                                        passwordController.text,
                                      );
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                  _message('Contraseña actualizada con éxito');
                                } catch (e) {
                                  setSheetState(() {
                                    saving = false;
                                    error = AuthRepository.friendlyError(e);
                                  });
                                }
                              },
                        child: saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Guardar nueva contraseña'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).asData?.value;
    final household = ref.watch(householdProvider).asData?.value;
    final members = ref.watch(membersProvider).asData?.value ?? const [];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        children: [
          const ScreenHeader(
            title: 'Mi hogar',
            subtitle: 'Las cuentas claras de los dos',
          ),
          const SizedBox(height: 18),
          SoftCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                _Avatar(name: profile?.displayName ?? '?', size: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.displayName ?? 'Tu perfil',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        household?.name ?? 'Hogarcito',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          members.length <= 1
                              ? 'Falta invitar a tu pareja'
                              : '${members.length} integrantes',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Invitar a mi pareja'),
          SoftCard(
            color: AppColors.mint,
            borderColor: AppColors.mint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Compartí este código. La otra persona lo ingresa al crear su cuenta.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warmWhite,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          household?.inviteCode ?? '······',
                          style: const TextStyle(
                            fontSize: 24,
                            letterSpacing: 6,
                            fontWeight: FontWeight.w800,
                            color: AppColors.charcoal,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copiar código',
                        onPressed: household == null
                            ? null
                            : () => _copyCode(context, household.inviteCode),
                        icon: const Icon(Icons.copy_rounded, size: 20),
                        color: AppColors.charcoal,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Integrantes'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                if (members.isEmpty)
                  const ListTile(
                    leading: CircleIcon(
                      icon: Icons.group_outlined,
                      color: AppColors.verdigris,
                    ),
                    title: Text(
                      'Todavía no hay integrantes',
                      style: TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      'Invitá a tu pareja con el código.',
                      style: TextStyle(fontSize: 12),
                    ),
                  )
                else
                  for (var i = 0; i < members.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 68),
                    ListTile(
                      leading: _Avatar(
                        name: members[i].displayName,
                        size: 42,
                      ),
                      title: Text(
                        members[i].displayName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        i == 0 ? 'Creó el hogar' : 'Invitado',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Planilla'),
          SoftCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: const CircleIcon(
                icon: Icons.table_view_outlined,
                color: AppColors.charcoal,
                background: AppColors.sand,
              ),
              title: const Text(
                'Exportar a Excel',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Mismas hojas y fórmulas, con todos los meses cargados.',
                style: TextStyle(fontSize: 12),
              ),
              trailing: _exporting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : const Icon(Icons.ios_share, size: 20),
              onTap: _exporting ? null : _export,
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Ajustes'),
          SoftCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: const CircleIcon(
                    icon: Icons.category_outlined,
                    color: AppColors.verdigris,
                    background: AppColors.mint,
                  ),
                  title: const Text(
                    'Categorías',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Renombrar o sumar categorías de gastos e ingresos.',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => context.push('/categorias'),
                ),
                const Divider(height: 1, indent: 68),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: const CircleIcon(
                    icon: Icons.lock_outline,
                    color: AppColors.charcoal,
                    background: AppColors.sand,
                  ),
                  title: const Text(
                    'Cambiar contraseña',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Actualizar la contraseña de tu cuenta.',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () => _changePassword(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: () => _signOut(context, ref),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: AppColors.burntPeach,
              side: const BorderSide(color: AppColors.burntPeach),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Cerrar sesión'),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text(
              'Hogarcito · versión 0.4',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.mint,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.warmWhite, width: 2),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: AppColors.charcoal,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
