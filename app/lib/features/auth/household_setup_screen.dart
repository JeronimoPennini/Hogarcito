import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_providers.dart';

class HouseholdSetupScreen extends ConsumerStatefulWidget {
  const HouseholdSetupScreen({super.key});

  @override
  ConsumerState<HouseholdSetupScreen> createState() =>
      _HouseholdSetupScreenState();
}

class _HouseholdSetupScreenState
    extends ConsumerState<HouseholdSetupScreen> {
  final _nameController = TextEditingController();
  final _householdController = TextEditingController(text: 'Hogarcito');
  final _codeController = TextEditingController();

  bool _creating = false;
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider).asData?.value;
    _nameController.text = profile?.displayName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _householdController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_nameController.text.trim().isEmpty) {
      _showMessage('Poné tu nombre');
      return;
    }
    setState(() => _creating = true);
    try {
      await ref.read(authRepositoryProvider).createHousehold(
            displayName: _nameController.text,
            householdName: _householdController.text,
          );
      _refresh();
    } catch (error) {
      if (mounted) _showMessage(AuthRepository.friendlyError(error));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _join() async {
    final code = _codeController.text.trim();
    if (code.length < 4) {
      _showMessage('Ingresá el código que te pasó tu pareja');
      return;
    }
    if (_nameController.text.trim().isEmpty) {
      _showMessage('Poné tu nombre');
      return;
    }
    setState(() => _joining = true);
    try {
      await ref.read(authRepositoryProvider).joinHousehold(
            inviteCode: code,
            displayName: _nameController.text,
          );
      _refresh();
    } catch (error) {
      if (mounted) _showMessage(AuthRepository.friendlyError(error));
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  void _refresh() {
    ref.invalidate(profileProvider);
    ref.invalidate(householdProvider);
    ref.invalidate(membersProvider);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tu hogar'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const ScreenHeader(
              title: 'Empecemos',
              subtitle: 'Un hogar, una economía',
            ),
            const SizedBox(height: 8),
            Text(
              'Creá el hogar y compartí el código con tu pareja, o unite al hogar que ya existe.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Tu nombre',
                hintText: 'Lara o Jero',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 22),
            SoftCard(
              color: AppColors.mint,
              borderColor: AppColors.mint,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleIcon(
                        icon: Icons.add_home_outlined,
                        color: AppColors.verdigris,
                        background: Colors.white,
                        size: 40,
                      ),
                      const SizedBox(width: 12),
                      Text('Crear un hogar', style: textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Te vamos a dar un código para invitar a tu pareja.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _householdController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del hogar',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: (_creating || _joining) ? null : _create,
                    child: _creating
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Crear hogar'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SoftCard(
              color: AppColors.peach,
              borderColor: AppColors.peach,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const CircleIcon(
                        icon: Icons.group_add_outlined,
                        color: AppColors.burntPeach,
                        background: Colors.white,
                        size: 40,
                      ),
                      const SizedBox(width: 12),
                      Text('Unirme a un hogar',
                          style: textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Ingresá el código de 6 caracteres que te compartieron.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Código de invitación',
                      hintText: 'ABC123',
                      counterText: '',
                      prefixIcon: Icon(Icons.key_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: (_creating || _joining) ? null : _join,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      foregroundColor: AppColors.charcoal,
                      backgroundColor: AppColors.warmWhite,
                      side: const BorderSide(color: AppColors.charcoal),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _joining
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : const Text('Unirme'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
