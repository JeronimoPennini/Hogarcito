import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/amount_input_formatter.dart';
import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/category_dialog.dart';
import '../../core/widgets/category_icon.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/finance.dart';
import '../auth/auth_providers.dart';
import '../card/card_providers.dart';
import 'finance_providers.dart';

/// Abre la carga rápida. Es la acción principal de la app.
Future<void> showQuickAddSheet(
  BuildContext context, {
  Income? income,
  Expense? expense,
  bool startIncome = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => QuickAddSheet(
      income: income,
      expense: expense,
      startIncome: startIncome,
    ),
  );
}

/// Abre la edición de un gasto existente (permite cambiar categoría, monto, etc.).
Future<void> showEditExpenseSheet(BuildContext context, Expense expense) {
  return showQuickAddSheet(context, expense: expense);
}

class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({
    super.key,
    this.income,
    this.expense,
    this.startIncome = false,
  });
  final Income? income;
  final Expense? expense;
  final bool startIncome;

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  final _amount = TextEditingController();
  final _detail = TextEditingController();

  bool _saving = false;
  String _currency = 'ARS';
  String? _categoryId;
  String? _paidBy;
  DateTime? _date;
  String? _error;

  /// 0 = gasto, 1 = ingreso, 2 = compra con tarjeta.
  int _mode = 0;
  int _installments = 1;
  late DateTime _cardMonth;

  bool get _isEditingExpense => widget.expense != null;
  bool get _isIncome => _mode == 1;
  bool get _isCard => _mode == 2;

  @override
  void initState() {
    super.initState();
    final month = ref.read(selectedMonthProvider);
    final today = DateTime.now();
    _date = (today.year == month.year && today.month == month.month)
        ? DateTime(today.year, today.month, today.day)
        : month;
    _cardMonth = month;
    _paidBy = ref.read(profileProvider).asData?.value?.id;
    final expense = widget.expense;
    if (expense != null) {
      _mode = 0;
      _amount.text = Formats.formatEditableAmount(expense.amount);
      _detail.text = expense.detail ?? '';
      _currency = expense.currency;
      _categoryId = expense.categoryId;
      _paidBy = expense.paidBy;
      _date = expense.occurredOn;
      _cardMonth = expense.period;
      return;
    }
    final income = widget.income;
    if (widget.startIncome || income != null) _mode = 1;
    if (income != null) {
      _amount.text = Formats.formatEditableAmount(income.amount);
      _detail.text = income.detail ?? '';
      _currency = income.currency;
      _categoryId = income.categoryId;
      _paidBy = income.receivedBy;
      _date = income.occurredOn;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _detail.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final month = ref.read(selectedMonthProvider);
    final first = DateTime(month.year, month.month);
    final last = DateTime(month.year, month.month + 1, 0);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? first,
      firstDate: first,
      lastDate: last,
      helpText: '¿Qué día fue?',
      cancelText: 'Cancelar',
      confirmText: 'Listo',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _deleteExpense() async {
    final expense = widget.expense;
    if (expense == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Eliminar este gasto?'),
        content: const Text(
          'Se borra del mes. Si fue un error, lo podés volver a cargar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _saving = true);
    try {
      await ref.read(movementActionsProvider).deleteExpense(expense.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gasto eliminado')));
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'No se pudo eliminar el gasto.';
        });
      }
    }
  }

  Future<void> _deleteIncome() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Eliminar este ingreso?'),
        content: Text(
          'Se quitarán ${Formats.money(widget.income!.amount, widget.income!.currency)} de los ingresos del mes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _saving = true);
    try {
      await ref.read(movementActionsProvider).deleteIncome(widget.income!.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Ingreso eliminado')));
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'No se pudo eliminar el ingreso.';
        });
      }
    }
  }

  Future<void> _save() async {
    final amount = Formats.parseAmount(_amount.text);
    if (amount == null) {
      setState(() => _error = 'Poné un monto mayor a cero.');
      return;
    }
    if (_isCard) {
      if (_detail.text.trim().isEmpty) {
        setState(() => _error = 'Poné el nombre del producto.');
        return;
      }
    } else if (_categoryId == null) {
      setState(() => _error = 'Elegí una categoría.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final period = ref.read(selectedMonthProvider);
    final actions = ref.read(movementActionsProvider);

    try {
      if (_isEditingExpense) {
        await actions.updateExpense(
          id: widget.expense!.id,
          categoryId: _categoryId!,
          amount: amount,
          currency: _currency,
          occurredOn: _date,
          detail: _detail.text,
          paidBy: _paidBy,
        );
      } else if (_isCard) {
        await ref
            .read(cardActionsProvider)
            .addPurchase(
              product: _detail.text,
              total: amount,
              installments: _installments,
              firstPeriod: _cardMonth,
            );
      } else if (_isIncome) {
        await actions.saveIncome(
          id: widget.income?.id,
          period: period,
          categoryId: _categoryId!,
          amount: amount,
          currency: _currency,
          occurredOn: _date,
          detail: _detail.text,
          receivedBy: _paidBy,
        );
      } else {
        await actions.addExpense(
          period: period,
          categoryId: _categoryId!,
          amount: amount,
          currency: _currency,
          occurredOn: _date,
          detail: _detail.text,
          paidBy: _paidBy,
        );
      }
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditingExpense
                ? 'Gasto actualizado'
                : (_isCard
                    ? 'Compra guardada'
                    : (_isIncome ? 'Ingreso guardado' : 'Gasto guardado')),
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

  Future<void> _createCategory() async {
    final result = await showCategoryDialog(
      context,
      title: 'Nueva categoría',
    );
    if (result == null || !mounted) return;
    try {
      final id = await ref
          .read(categoryActionsProvider)
          .add(
            kind: _isIncome ? 'income' : 'expense',
            name: result.name,
            icon: result.icon,
            color: result.color,
          );
      if (!mounted) return;
      setState(() => _categoryId = id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo crear la categoría.');
    }
  }

  void _openCategories() {
    GoRouter.of(context).push('/categorias');
  }

  Widget _detailField({required String label, String? hint}) {
    return TextField(
      controller: _detail,
      maxLines: _isIncome ? null : 1,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).asData?.value ?? const [];
    final members = ref.watch(membersProvider).asData?.value ?? const [];
    final month = ref.watch(selectedMonthProvider);
    final kind = _isIncome ? 'income' : 'expense';
    final visible = categories.where((c) => c.kind == kind).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
                  Expanded(
                    child: Text(
                      _isEditingExpense
                          ? 'Editar gasto'
                          : (_isCard
                              ? 'Compra con tarjeta'
                              : widget.income != null
                              ? 'Editar ingreso'
                              : (_isIncome ? 'Nuevo ingreso' : 'Nuevo gasto')),
                      style: const TextStyle(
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
              if (_isEditingExpense)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _saving ? null : _deleteExpense,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Eliminar gasto'),
                  ),
                )
              else if (widget.income != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _saving ? null : _deleteIncome,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Eliminar ingreso'),
                  ),
                )
              else
                PillTabs(
                  selected: _mode,
                  labels: const ['Gasto', 'Ingreso', 'Tarjeta'],
                  onChanged: (value) => setState(() {
                    _mode = value;
                    _categoryId = null;
                    _error = null;
                  }),
                ),
              const SizedBox(height: 18),
              _AmountField(
                controller: _amount,
                currency: _isCard ? 'ARS' : _currency,
                showCurrency: !_isCard,
                label: _isCard ? 'Total de la compra' : 'Monto',
                onCurrencyChanged: (value) => setState(() => _currency = value),
                onChanged: (_) => setState(() {}),
              ),
              if (_isCard) ...[
                const SizedBox(height: 14),
                _detailField(label: 'Producto', hint: 'Ej.: heladera'),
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
                    month: _cardMonth,
                    onPrevious: () => setState(
                      () => _cardMonth = Formats.addMonths(_cardMonth, -1),
                    ),
                    onNext: () => setState(
                      () => _cardMonth = Formats.addMonths(_cardMonth, 1),
                    ),
                  ),
                ),
                if (Formats.parseAmount(_amount.text) != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    '$_installments '
                    '${_installments == 1 ? 'cuota' : 'cuotas'} de '
                    '${Formats.ars(Formats.parseAmount(_amount.text)! / _installments)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.verdigris,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  'La compra se suma a la matriz de la tarjeta. El gasto se '
                  'registra recién cuando pagás el resumen.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: AppColors.ink.withValues(alpha: 0.55),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    const MiniLabel('Categoría'),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _saving ? null : _createCategory,
                      icon: const Icon(Icons.add_rounded, size: 15),
                      label: const Text(
                        'Nueva',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.verdigris,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openCategories,
                      icon: const Icon(Icons.edit_outlined, size: 13),
                      label: const Text(
                        'Editar',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.muted,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (visible.isEmpty)
                  const Text(
                    'Todavía no hay categorías cargadas.',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in visible)
                        _CategoryChip(
                          category: category,
                          selected: category.id == _categoryId,
                          onTap: () =>
                              setState(() => _categoryId = category.id),
                        ),
                    ],
                  ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _FieldButton(
                        icon: Icons.calendar_today_rounded,
                        label: _date == null
                            ? 'Sin fecha'
                            : Formats.date(_date!),
                        onTap: _pickDate,
                      ),
                    ),
                    if (_date != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Quitar fecha',
                        onPressed: () => setState(() => _date = null),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        color: AppColors.muted,
                      ),
                    ],
                  ],
                ),
                if (members.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  MiniLabel(_isIncome ? 'Cobró' : 'Pagó'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final member in members)
                        _MemberChip(
                          name: member.displayName,
                          selected: member.id == _paidBy,
                          onTap: () => setState(
                            () => _paidBy = member.id == _paidBy
                                ? null
                                : member.id,
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                _detailField(
                  label: 'Detalle (opcional)',
                  hint: 'Ej.: feria del sábado',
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
                          _isEditingExpense
                              ? 'Guardar cambios'
                              : (_isCard
                                  ? 'Guardar compra'
                                  : (_isIncome
                                        ? 'Guardar ingreso'
                                        : 'Guardar gasto')),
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
    this.onChanged,
    this.showCurrency = true,
    this.label = 'Monto',
  });

  final TextEditingController controller;
  final String currency;
  final ValueChanged<String> onCurrencyChanged;
  final ValueChanged<String>? onChanged;
  final bool showCurrency;
  final String label;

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
              MiniLabel(label),
              const Spacer(),
              if (showCurrency)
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
            onChanged: onChanged,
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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

class _FieldButton extends StatelessWidget {
  const _FieldButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppColors.verdigris),
            const SizedBox(width: 9),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.expand_more_rounded,
              size: 18,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _InstallmentsStepper extends StatelessWidget {
  const _InstallmentsStepper({required this.value, required this.onChanged});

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
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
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
            onPressed: value < 60 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
            color: AppColors.charcoal,
          ),
        ],
      ),
    );
  }
}
