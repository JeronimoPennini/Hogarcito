import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/amount_input_formatter.dart';
import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/card.dart' show splitInstallments;
import 'debts_providers.dart';

Future<void> showDebtAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const DebtAddSheet(),
  );
}

class DebtAddSheet extends ConsumerStatefulWidget {
  const DebtAddSheet({super.key});

  @override
  ConsumerState<DebtAddSheet> createState() => _DebtAddSheetState();
}

class _DebtAddSheetState extends ConsumerState<DebtAddSheet> {
  final _name = TextEditingController();
  final _total = TextEditingController();
  final _creditor = TextEditingController();
  final _notes = TextEditingController();

  String _currency = 'ARS';
  int _installments = 6;
  DateTime _firstPeriod = Formats.monthStart(DateTime.now());
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _total.dispose();
    _creditor.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Poné un nombre para la deuda.');
      return;
    }
    final total = Formats.parseAmount(_total.text);
    if (total == null) {
      setState(() => _error = 'Poné el monto total de la deuda.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      await ref.read(debtActionsProvider).addDebt(
            name: name,
            originalAmount: total,
            currency: _currency,
            installments: _installments,
            firstPeriod: _firstPeriod,
            creditor: _creditor.text,
            notes: _notes.text,
          );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Deuda guardada')),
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
    final preview = total == null
        ? null
        : splitInstallments(total, _installments);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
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
                      'Nueva deuda',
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
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  hintText: 'Ej.: Onix',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _total,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: const [
                        ThousandsSeparatorInputFormatter(),
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Monto total',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  for (final option in const ['ARS', 'USD'])
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _currency = option),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _currency == option
                                ? AppColors.charcoal
                                : AppColors.softSand,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _currency == option
                                  ? Colors.white
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const MiniLabel('Cuotas'),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Menos cuotas',
                    onPressed: _installments <= 1
                        ? null
                        : () => setState(() => _installments--),
                    icon: const Icon(Icons.remove_circle_outline, size: 22),
                  ),
                  Text(
                    '$_installments',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Más cuotas',
                    onPressed: _installments >= 60
                        ? null
                        : () => setState(() => _installments++),
                    icon: const Icon(Icons.add_circle_outline, size: 22),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const MiniLabel('Primera cuota'),
                  const Spacer(),
                  MonthSelector(
                    month: _firstPeriod,
                    onPrevious: () => setState(
                      () => _firstPeriod = Formats.addMonths(_firstPeriod, -1),
                    ),
                    onNext: () => setState(
                      () => _firstPeriod = Formats.addMonths(_firstPeriod, 1),
                    ),
                  ),
                ],
              ),
              if (preview != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softSand,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 18,
                        color: AppColors.burntPeach,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$_installments cuotas de '
                          '${_currency == 'ARS' ? Formats.ars(preview.first) : Formats.usd(preview.first)}'
                          ' · ${Formats.month(_firstPeriod)} a '
                          '${Formats.month(Formats.addMonths(_firstPeriod, _installments - 1))}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.ink,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              TextField(
                controller: _creditor,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'A quién se le debe (opcional)',
                ),
              ),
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
                      : const Text('Guardar deuda'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
