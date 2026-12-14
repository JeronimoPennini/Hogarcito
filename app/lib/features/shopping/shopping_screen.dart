import 'dart:convert';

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

typedef _Product = ({String name, String date});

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
        (name: row['name'] as String, date: row['date'] as String),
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

  Future<void> _add() async {
    final name = _input.text.trim();
    if (_busy || name.isEmpty || _items == null) return;
    final product = (name: name, date: Formats.date(DateTime.now()));
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final items = [product, ...await _read()];
      await _storage.setString(
        widget.storageKey,
        jsonEncode([
          for (final item in items) {'name': item.name, 'date': item.date},
        ]),
      );
      if (!mounted) return;
      _items = items;
      _input.clear();
      if (_scroll.hasClients) _scroll.jumpTo(0);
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
                        itemBuilder: (_, index) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(items[index].name),
                          trailing: Text(
                            items[index].date,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
