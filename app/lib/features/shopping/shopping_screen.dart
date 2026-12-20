import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/shopping.dart';
import '../auth/auth_providers.dart';
import 'shopping_providers.dart';

class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key, this.storageKey});

  final String? storageKey;

  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _input.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(shoppingActionsProvider).add(name);
      if (!mounted) return;
      _input.clear();
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } catch (_) {
      if (mounted) {
        _error = 'No se pudo agregar. Revisá tu conexión y probá de nuevo.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle(ShoppingItem item) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(shoppingActionsProvider).toggle(item.id, !item.bought);
    } catch (_) {
      if (mounted) {
        _error = 'No se pudo actualizar. Probá de nuevo.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearBought() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(shoppingActionsProvider).clearBought();
    } catch (_) {
      if (mounted) {
        _error = 'No se pudieron limpiar los comprados. Probá de nuevo.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _manage(ShoppingItem item, {required bool delete}) async {
    if (_busy) return;
    var name = item.name;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(delete ? '¿Eliminar producto?' : 'Editar producto'),
          scrollable: true,
          content: delete
              ? Text('Se quitará “${item.name}” de la lista.')
              : TextFormField(
                  autofocus: true,
                  initialValue: item.name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Producto'),
                  onChanged: (value) => refresh(() => name = value.trim()),
                  onFieldSubmitted: (_) {
                    if (name.isNotEmpty) Navigator.pop(dialog, true);
                  },
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: name.isEmpty
                  ? null
                  : () => Navigator.pop(dialog, true),
              child: Text(delete ? 'Eliminar' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final actions = ref.read(shoppingActionsProvider);
      if (delete) {
        await actions.delete(item.id);
      } else {
        await actions.rename(item.id, name);
      }
    } catch (_) {
      if (mounted) {
        _error = 'No se pudo guardar. Probá de nuevo.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncItems = ref.watch(shoppingItemsProvider);
    final members = ref.watch(membersProvider).asData?.value ?? const [];

    String? memberName(String? id) {
      if (id == null) return null;
      for (final member in members) {
        if (member.id == id) return member.displayName;
      }
      return null;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenHeader(
              title: 'Lista de compras',
              subtitle: 'Compartida en tiempo real con tu hogar',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    readOnly: _busy,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onEditingComplete: () {},
                    onSubmitted: (_) => _add(),
                    decoration: const InputDecoration(
                      labelText: 'Producto',
                      hintText: 'Ej. Leche',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  tooltip: 'Agregar producto',
                  onPressed: _busy ? null : _add,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(fontSize: 12.5, color: AppColors.rose),
              ),
            ],
            if (asyncItems.asData?.value case final items?
                when items.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      () {
                        final pending = items.where((i) => !i.bought).length;
                        final bought = items.length - pending;
                        if (bought == 0) return '$pending por comprar';
                        return '$pending por comprar · $bought comprados';
                      }(),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (items.any((i) => i.bought))
                    TextButton.icon(
                      onPressed: _busy ? null : _clearBought,
                      icon: const Icon(Icons.cleaning_services_outlined, size: 16),
                      label: const Text('Limpiar comprados'),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: asyncItems.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(shoppingItemsProvider),
                    child: const Text(
                      'No se pudo cargar la lista. Reintentar',
                    ),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: () =>
                          ref.refresh(shoppingItemsProvider.future),
                      child: ListView(
                        children: const [
                          SizedBox(height: 80),
                          Center(
                            child: Text(
                              'Agregá el primer producto para empezar.',
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () => ref.refresh(shoppingItemsProvider.future),
                    child: ListView.separated(
                      controller: _scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppColors.hairline),
                      itemBuilder: (_, index) {
                        final item = items[index];
                        final author = memberName(item.createdBy);
                        final dateText = Formats.date(item.createdAt.toLocal());
                        final subtitle = author == null
                            ? dateText
                            : '$dateText · $author';
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: _busy ? null : () => _toggle(item),
                          leading: Checkbox(
                            value: item.bought,
                            onChanged: _busy ? null : (_) => _toggle(item),
                          ),
                          title: Text(
                            item.name,
                            style: item.bought
                                ? const TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                    color: AppColors.muted,
                                  )
                                : null,
                          ),
                          subtitle: Text(subtitle),
                          trailing: PopupMenuButton<String>(
                            tooltip: 'Opciones de ${item.name}',
                            enabled: !_busy,
                            onSelected: (action) =>
                                _manage(item, delete: action == 'delete'),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Editar'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Eliminar'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
