import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/amount_input_formatter.dart';
import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ui.dart';
import '../finance/finance_providers.dart';
import 'card_providers.dart';

/// Abre la carga de una compra en cuotas.
Future<void> showAddPurchaseSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddPurchaseSheet(),
  );
}

class AddPurchaseSheet extends ConsumerStatefulWidget {
  const AddPurchaseSheet({super.key});

  @override
  ConsumerState<AddPurchaseSheet> createState() => _AddPurchaseSheetState();
}

class _AddPurchaseSheetState extends ConsumerState<AddPurchaseSheet> {
  final _product = TextEditingController();
  final _total = TextEditingController();
  final _notes = TextEditingController();

  late DateTime _month;
  int _installments = 1;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final selected = ref.read(selectedMonthProvider);
    final today = DateTime.now();
    _month = (today.year == selected.year && today.month == selected.month)
        ? Formats.monthStart(today)
        : selected;
  }

  @override
  void dispose() {
    _product.dispose();
    _total.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_product.text.trim().isEmpty) {
      setState(() => _error = 'Poné el nombre del producto.');
      return;
    }
    final total = Formats.parseAmount(_total.text);
    if (total == null) {
      setState(() => _error = 'Poné un total mayor a cero.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await ref.read(cardActionsProvider).addPurchase(
            product: _product.text,
            total: total,
            installments: _installments,
            firstPeriod: _month,
            notes: _notes.text,
          );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Compra guardada')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar. Fijate la conexión y probá de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = Formats.parseAmount(_total.text);
    final perInstallment =
        total == null ? null : total / _installments;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        decoration: const BoxDecoration(
          color: AppColors.ivory,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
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
                      'Nueva compra en cuotas',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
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
              const SizedBox(height: 8),
              TextField(
                controller: _product,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Producto',
                  hintText: 'Ej.: heladera',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _total,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [ThousandsSeparatorInputFormatter()],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Total de la compra',
                  prefixText: '\$ ',
                  hintText: '0',
                ),
              ),
              const SizedBox(height: 18),
              const MiniLabel('Cuotas'),
              const SizedBox(height: 8),
              _InstallmentsStepper(
                value: _installments,
                onChanged: (value) => setState(() => _installments = value),
              ),
              const SizedBox(height: 18),
              const MiniLabel('Primer cuota'),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: MonthSelector(
                  month: _month,
                  onPrevious: () => setState(
                    () => _month = Formats.addMonths(_month, -1),
                  ),
                  onNext: () => setState(
                    () => _month = Formats.addMonths(_month, 1),
                  ),
                ),
              ),
              if (perInstallment != null) ...[
                const SizedBox(height: 14),
                Text(
                  '$_installments ${_installments == 1 ? 'cuota' : 'cuotas'} '
                  'de ${Formats.ars(perInstallment)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.verdigris,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _notes,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nota (opcional)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.burntPeach,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar compra'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InstallmentsStepper extends StatelessWidget {
  const _InstallmentsStepper({
    required this.value,
    required this.onChanged,
  });

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Menos cuotas',
            onPressed:
                value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
            color: AppColors.charcoal,
          ),
          Expanded(
            child: Center(
              child: Text(
                '$value ${value == 1 ? 'cuota' : 'cuotas'}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Más cuotas',
            onPressed:
                value < 60 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
            color: AppColors.charcoal,
          ),
        ],
      ),
    );
  }
}
