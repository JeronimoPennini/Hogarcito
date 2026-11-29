import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Resultado del diálogo de monto: `cleared` borra el valor guardado,
/// `amount` es el número nuevo y `null` significa que se canceló.
typedef MoneyDialogResult = ({bool cleared, double? amount});

/// Pide un monto simple (cotización, saldo de una cuenta).
Future<MoneyDialogResult?> showMoneyDialog(
  BuildContext context, {
  required String title,
  required String label,
  String? helper,
  double? initial,
  String confirmLabel = 'Guardar',
  bool allowZero = false,
  bool allowClear = false,
}) {
  return showDialog<MoneyDialogResult>(
    context: context,
    builder: (context) => _MoneyDialog(
      title: title,
      label: label,
      helper: helper,
      initial: initial,
      confirmLabel: confirmLabel,
      allowZero: allowZero,
      allowClear: allowClear,
    ),
  );
}

class _MoneyDialog extends StatefulWidget {
  const _MoneyDialog({
    required this.title,
    required this.label,
    required this.confirmLabel,
    required this.allowZero,
    required this.allowClear,
    this.helper,
    this.initial,
  });

  final String title;
  final String label;
  final String? helper;
  final double? initial;
  final String confirmLabel;
  final bool allowZero;
  final bool allowClear;

  @override
  State<_MoneyDialog> createState() => _MoneyDialogState();
}

class _MoneyDialogState extends State<_MoneyDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial == null ? '' : plainAmount(widget.initial!),
  );
  String? _error;

  /// Número sin separadores de miles ni símbolo, para editar cómodo.
  static String plainAmount(double value) {
    final decimals = value == value.roundToDouble() ? 0 : 2;
    return value.toStringAsFixed(decimals).replaceAll('.', ',');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? _parse() {
    var text = _controller.text.trim().replaceAll(RegExp(r'[^0-9.,]'), '');
    if (text.isEmpty) return null;
    if (text.contains(',')) {
      text = text.replaceAll('.', '').replaceAll(',', '.');
    } else {
      final parts = text.split('.');
      if (parts.length > 1 && parts.last.length == 3) {
        text = parts.join();
      }
    }
    return double.tryParse(text);
  }

  void _save() {
    final value = _parse();
    if (value == null || value < 0) {
      setState(() => _error = 'Poné un número válido.');
      return;
    }
    if (!widget.allowZero && value == 0) {
      setState(() => _error = 'Tiene que ser mayor a cero.');
      return;
    }
    Navigator.of(context).pop((cleared: false, amount: value));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.helper != null) ...[
            Text(
              widget.helper!,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: InputDecoration(
              labelText: widget.label,
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          if (widget.allowClear && widget.initial != null) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => Navigator.of(
                context,
              ).pop((cleared: true, amount: null)),
              icon: const Icon(Icons.backspace_outlined, size: 16),
              label: const Text('Borrar valor'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.burntPeach,
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _save, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
