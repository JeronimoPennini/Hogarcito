import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ui.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key, required this.storageKey});

  final String storageKey;

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

typedef _Product = ({String name, String date, bool bought});

class _ShoppingScreenState extends State<ShoppingScreen> {
  final _storage = SharedPreferencesAsync();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<_Product>? _items;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<List<_Product>> _read() async {
    final raw = await _storage.getString(widget.storageKey);
    if (raw == null) return [];
    return [
      for (final row in jsonDecode(raw) as List)
        (
          name: row['name'] as String,
          date: row['date'] as String,
          bought: row['bought'] as bool? ?? false,
        ),
    ];
  }

  Future<void> _load() async {
    try {
      final items = await _read();
      if (mounted) setState(() => _items = items);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo leer la lista.');
    }
  }

  void _add() {
    final name = _input.text.trim();
    if (name.isEmpty) return;
    final product = (
      name: name,
      date: Formats.date(DateTime.now()),
      bought: false,
    );
    _save((items) => items.insert(0, product), adding: true);
  }

  void _toggle(int index) {
    final item = _items![index];
    _save(
      (items) => items[index] = (
        name: item.name,
        date: item.date,
        bought: !item.bought,
      ),
    );
  }

  Future<void> _manage(int index, {required bool delete}) async {
    final item = _items![index];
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
    await _save((items) {
      if (delete) {
        items.removeAt(index);
      } else {
        items[index] = (name: name, date: item.date, bought: item.bought);
      }
    });
  }

  Future<void> _save(
    void Function(List<_Product>) change, {
    bool adding = false,
  }) async {
    if (_busy || _items == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final items = await _read();
      if (!mounted) return;
      if (!adding && !listEquals(items, _items)) {
        _items = items;
        _error = 'La lista cambió. Revisala y volvé a intentarlo.';
        return;
      }
      change(items);
      await _storage.setString(
        widget.storageKey,
        jsonEncode([
          for (final item in items)
            {'name': item.name, 'date': item.date, 'bought': item.bought},
        ]),
      );
      if (!mounted) return;
      _items = items;
      if (adding) {
        _input.clear();
        if (_scroll.hasClients) _scroll.jumpTo(0);
      }
    } catch (_) {
      _error = 'No se pudo guardar. Volvé a intentarlo.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenHeader(
              title: 'Lista de compras',
              subtitle: 'Guardada en este dispositivo',
            ),
            const SizedBox(height: 16),
            if (items == null)
              Center(
                child: _error == null
                    ? const CircularProgressIndicator()
                    : TextButton(
                        onPressed: _load,
                        child: Text('$_error Reintentar'),
                      ),
              )
            else ...[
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
              if (_error != null) Text(_error!),
              const SizedBox(height: 16),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Text('Agregá el primer producto para empezar.'),
                      )
                    : ListView.separated(
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.hairline),
                        itemBuilder: (_, index) {
                          final item = items[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            onTap: _busy ? null : () => _toggle(index),
                            leading: Checkbox(
                              value: item.bought,
                              onChanged: _busy ? null : (_) => _toggle(index),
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
                            subtitle: Text(item.date),
                            trailing: PopupMenuButton<String>(
                              tooltip: 'Opciones de ${item.name}',
                              enabled: !_busy,
                              onSelected: (action) =>
                                  _manage(index, delete: action == 'delete'),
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
              ),
            ],
          ],
        ),
      ),
    );
  }
}
