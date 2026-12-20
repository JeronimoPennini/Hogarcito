import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'category_icon.dart';

typedef CategoryDialogResult = ({String name, String? icon, String? color});

/// Diálogo seguro para crear o editar una categoría (nombre + ícono + color).
/// Usa un StatefulWidget propio para disponer el controlador recién al
/// desmontar el diálogo y no durante la animación de cierre.
Future<CategoryDialogResult?> showCategoryDialog(
  BuildContext context, {
  required String title,
  String? initialName,
  String? initialIcon,
  String? initialColor,
}) {
  return showDialog<CategoryDialogResult>(
    context: context,
    builder: (_) => _CategoryDialog(
      title: title,
      initialName: initialName,
      initialIcon: initialIcon,
      initialColor: initialColor,
    ),
  );
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({
    required this.title,
    this.initialName,
    this.initialIcon,
    this.initialColor,
  });

  final String title;
  final String? initialName;
  final String? initialIcon;
  final String? initialColor;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _controller;
  late String _selectedIcon;
  late String _selectedColor;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName ?? '');
    _selectedIcon =
        widget.initialIcon != null &&
            categoryIconOptions.contains(widget.initialIcon)
        ? widget.initialIcon!
        : 'category';
    _selectedColor =
        widget.initialColor != null &&
            categoryColor(widget.initialColor) != null
        ? widget.initialColor!
        : categoryColorOptions.first;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(
      context,
    ).pop((name: name, icon: _selectedIcon, color: _selectedColor));
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = categoryColor(_selectedColor) ?? AppColors.verdigris;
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
              'Color',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final hex in categoryColorOptions)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() => _selectedColor = hex),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: categoryColor(hex),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selectedColor == hex
                              ? AppColors.charcoal
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: _selectedColor == hex
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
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
                            ? accentColor.withValues(alpha: 0.16)
                            : AppColors.ivory,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedIcon == iconName
                              ? accentColor
                              : AppColors.hairline,
                          width: _selectedIcon == iconName ? 1.8 : 1,
                        ),
                      ),
                      child: Icon(
                        categoryIcon(iconName),
                        size: 20,
                        color: _selectedIcon == iconName
                            ? accentColor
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
