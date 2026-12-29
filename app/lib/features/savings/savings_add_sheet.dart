import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/amount_input_formatter.dart';
import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/category_icon.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/finance.dart';
import '../auth/auth_providers.dart';
import '../finance/finance_providers.dart';
import 'savings_providers.dart';

Future<void> showSavingsAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const SavingsAddSheet(),
  );
}

class SavingsAddSheet extends ConsumerStatefulWidget {
  const SavingsAddSheet({super.key});

  @override
  ConsumerState<SavingsAddSheet> createState() => _SavingsAddSheetState();
}

class _SavingsAddSheetState extends ConsumerState<SavingsAddSheet> {
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  String _currency = 'ARS';
  String _direction = 'in';
  String? _instrumentId;
  String? _contributorId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _contributorId = ref.read(profileProvider).asData?.value?.id;
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = Formats.parseAmount(_amount.text);
    if (amount == null) {
      setState(() => _error = 'Poné un monto mayor a cero.');
      return;
    }
    if (_instrumentId == null) {
      setState(() => _error = 'Elegí dónde está guardada la plata.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final month = ref.read(selectedMonthProvider);

    try {
      await ref.read(savingsActionsProvider).addMovement(
            period: month,
            currency: _currency,
            instrumentCategoryId: _instrumentId!,
            amount: amount,
            direction: _direction,
            contributorId: _contributorId,
            notes: _notes.text,
          );
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _direction == 'in' ? 'Ahorro guardado' : 'Retiro guardado',
          ),
        ),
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
    final categories = ref.watch(categoriesProvider).asData?.value ?? const [];
    final members = ref.watch(membersProvider).asData?.value ?? const [];
    final month = ref.watch(selectedMonthProvider);
    final instruments = categories
        .where((category) => category.kind == 'saving')
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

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
                      'Sumar a ahorros',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  Text(
                    Formats.month(month),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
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
              PillTabs(
                selected: _direction == 'in' ? 0 : 1,
                labels: const ['Aporte', 'Retiro'],
                onChanged: (value) => setState(
                  () => _direction = value == 0 ? 'in' : 'out',
                ),
              ),
              const SizedBox(height: 18),
              _AmountField(
                controller: _amount,
                currency: _currency,
                onCurrencyChanged: (value) => setState(() => _currency = value),
              ),
              const SizedBox(height: 18),
              const MiniLabel('Dónde está'),
              const SizedBox(height: 10),
              if (instruments.isEmpty)
                const Text(
                  'Todavía no hay categorías de ahorro cargadas.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final instrument in instruments)
                      _InstrumentChip(
                        category: instrument,
                        selected: instrument.id == _instrumentId,
                        onTap: () => setState(
                          () => _instrumentId = instrument.id,
                        ),
                      ),
                  ],
                ),
              if (members.isNotEmpty) ...[
                const SizedBox(height: 18),
                const MiniLabel('Quién'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final member in members)
                      _MemberChip(
                        name: member.displayName,
                        selected: member.id == _contributorId,
                        onTap: () => setState(
                          () => _contributorId =
                              member.id == _contributorId ? null : member.id,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              TextField(
                controller: _notes,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nota (opcional)',
                  hintText: 'Ej.: guardados en el frasco',
                ),
              ),
              if (_direction == 'in') ...[
                const SizedBox(height: 12),
                Text(
                  'Se suma a tus ahorros y se registra como gasto del mes en Ahorros.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: AppColors.ink.withValues(alpha: 0.55),
                  ),
                ),
              ],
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
                      : Text(
                          _direction == 'in' ? 'Guardar aporte' : 'Guardar retiro',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.controller,
    required this.currency,
    required this.onCurrencyChanged,
  });

  final TextEditingController controller;
  final String currency;
  final ValueChanged<String> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MiniLabel('Monto'),
              const Spacer(),
              for (final option in const ['ARS', 'USD'])
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: GestureDetector(
                    onTap: () => onCurrencyChanged(option),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: currency == option
                            ? AppColors.charcoal
                            : AppColors.softSand,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        option,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: currency == option
                              ? Colors.white
                              : AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [ThousandsSeparatorInputFormatter()],
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: AppColors.ink,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: '0',
              hintStyle: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AppColors.ink.withValues(alpha: 0.18),
              ),
              prefixText: currency == 'ARS' ? '\$ ' : 'US\$ ',
              prefixStyle: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InstrumentChip extends StatelessWidget {
  const _InstrumentChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = categoryColor(category.color) ?? AppColors.verdigris;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.charcoal : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.charcoal : AppColors.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              categoryIcon(category.icon),
              size: 16,
              color: selected ? Colors.white : accent,
            ),
            const SizedBox(width: 7),
            Text(
              category.name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberChip extends StatelessWidget {
  const _MemberChip({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.mint : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.verdigris : AppColors.hairline,
          ),
        ),
        child: Text(
          name,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}
