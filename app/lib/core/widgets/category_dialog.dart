import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'category_icon.dart';

typedef CategoryDialogResult = ({String name, String? icon});

/// Diálogo seguro para crear o editar una categoría (nombre + ícono).
/// Usa un StatefulWidget propio para disponer el controlador recién al
/// desmontar el diálogo y no durante la animación de cierre.
Future<CategoryDialogResult?> showCategoryDialog(
  BuildContext context, {
  required String title,
  String? initialName,
  String? initialIcon,
  Color accentColor = AppColors.verdigris,
}) {
  return showDialog<CategoryDialogResult>(
    context: context,
    builder: (_) => _CategoryDialog(
      title: title,
      initialName: initialName,
      initialIcon: initialIcon,
      accentColor: accentColor,
    ),
  );
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({
    required this.title,
    this.initialName,
    this.initialIcon,
    required this.accentColor,
  });

  final String title;
  final String? initialName;
  final String? initialIcon;
  final Color accentColor;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _controller;
  late String _selectedIcon;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName ?? '');
    _selectedIcon =
        widget.initialIcon != null &&
            categoryIconOptions.contains(widget.initialIcon)
        ? widget.initialIcon!
        : 'category';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop((name: name, icon: _selectedIcon));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre'),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ícono',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final iconName in categoryIconOptions)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selectedIcon = iconName),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _selectedIcon == iconName
                            ? widget.accentColor.withValues(alpha: 0.16)
                            : AppColors.ivory,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedIcon == iconName
                              ? widget.accentColor
                              : AppColors.hairline,
                          width: _selectedIcon == iconName ? 1.8 : 1,
                        ),
                      ),
                      child: Icon(
                        categoryIcon(iconName),
                        size: 20,
                        color: _selectedIcon == iconName
                            ? widget.accentColor
                            : AppColors.charcoal,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _controller.text.trim().isEmpty ? null : _submit,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
