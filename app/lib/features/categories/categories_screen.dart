import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/category_icon.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/finance.dart';
import '../finance/finance_providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Volver',
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: AppColors.charcoal,
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'Categorías',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Se pueden renombrar y sumar nuevas. Los movimientos viejos '
              'conservan lo que tenían cargado.',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 22),
            async.when(
              loading: () => const SoftCard(
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
              ),
              error: (_, _) => const SoftCard(
                color: AppColors.rose,
                borderColor: AppColors.rose,
                child: Text(
                  'No se pudieron cargar las categorías.',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
              data: (categories) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CategorySection(
                    title: 'Gastos',
                    kind: 'expense',
                    categories: categories,
                  ),
                  const SizedBox(height: 22),
                  _CategorySection(
                    title: 'Ingresos',
                    kind: 'income',
                    categories: categories,
                  ),
                  const SizedBox(height: 18),
                  SoftCard(
                    color: AppColors.sand,
                    borderColor: AppColors.sand,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleIcon(
                          icon: Icons.info_outline,
                          color: Color(0xFFB98B26),
                          background: Colors.white70,
                          size: 38,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Las categorías no se borran: si cambia el nombre, '
                            'se renombra y el histórico queda prolijo.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color:
                                      AppColors.ink.withValues(alpha: 0.72),
                                ),
                          ),
                        ),
                      ],
                    ),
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

class _CategorySection extends ConsumerWidget {
  const _CategorySection({
    required this.title,
    required this.kind,
    required this.categories,
  });

  final String title;
  final String kind;
  final List<Category> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = categories.where((category) => category.kind == kind).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    Future<void> edit([Category? category]) async {
      final name = await _askName(
        context,
        title: category == null ? 'Nueva categoría' : 'Renombrar categoría',
        initial: category?.name,
      );
      if (name == null) return;
      final actions = ref.read(categoryActionsProvider);
      if (category == null) {
        await actions.add(kind: kind, name: name);
      } else {
        await actions.rename(category.id, name);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title,
          trailing: TextButton.icon(
            onPressed: () => edit(),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Nueva', style: TextStyle(fontSize: 12.5)),
          ),
        ),
        if (list.isEmpty)
          const SoftCard(
            padding: EdgeInsets.zero,
            child: EmptyState(
              icon: Icons.category_outlined,
              title: 'Sin categorías',
              message: 'Sumá la primera con el botón de arriba.',
            ),
          )
        else
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 58),
                  InkWell(
                    onTap: () => edit(list[i]),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                      child: Row(
                        children: [
                          CircleIcon(
                            icon: categoryIcon(list[i].icon),
                            color:
                                categoryColor(list[i].color) ??
                                AppColors.verdigris,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              list[i].name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.edit_outlined,
                            size: 15,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

Future<String?> _askName(
  BuildContext context, {
  required String title,
  String? initial,
}) {
  final controller = TextEditingController(text: initial ?? '');
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Nombre'),
        onSubmitted: (value) {
          final name = value.trim();
          if (name.isNotEmpty) Navigator.pop(context, name);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isNotEmpty) Navigator.pop(context, name);
          },
          child: const Text('Guardar'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}
