import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/category_icon.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/movement_tile.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/finance.dart';
import '../auth/auth_providers.dart';
import '../finance/finance_providers.dart';
import '../finance/quick_add_sheet.dart';
import '../projection/projection_card.dart';
import '../projection/projection_providers.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  int _tab = 0;

  void _shiftMonth(int delta) {
    ref.read(selectedMonthProvider.notifier).shift(delta);
  }

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
        children: [
          ScreenHeader(
            title: _tab == 1 ? 'Ingresos' : 'Gastos',
            subtitle: _tab == 1
                ? 'Todo lo que entra al hogar'
                : 'Todo lo que sale del hogar',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              MonthSelector(
                month: month,
                onPrevious: () => _shiftMonth(-1),
                onNext: () => _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PillTabs(
            selected: _tab,
            labels: const ['Gastos', 'Ingresos', 'Proyección'],
            onChanged: (value) => setState(() => _tab = value),
          ),
          const SizedBox(height: 20),
          if (_tab != 2)
            _MonthBody(showIncomes: _tab == 1)
          else
            _Projection(month: month),
        ],
      ),
    );
  }
}

class _MonthBody extends ConsumerWidget {
  const _MonthBody({required this.showIncomes});
  final bool showIncomes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(monthDataProvider);

    return data.when(
      loading: () => const _LoadingCard(),
      error: (_, _) =>
          _ErrorCard(onRetry: () => ref.invalidate(monthDataProvider)),
      data: (month) {
        final members = ref.watch(membersProvider).asData?.value ?? const [];
        final names = {for (final m in members) m.id: m.displayName};
        if (showIncomes) {
          final incomes = month.incomes.where((i) => !i.isCarryover).toList()
            ..sort((a, b) => b.shownDate.compareTo(a.shownDate));
          return SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                if (incomes.isEmpty)
                  const Text('Todavía no hay ingresos')
                else
                  const MiniLabel('Tocá un ingreso para editarlo o eliminarlo'),
                for (final income in incomes) ...[
                  const Divider(color: AppColors.hairline),
                  InkWell(
                    onTap: () => showQuickAddSheet(context, income: income),
                    child: MovementTile(
                      icon: categoryIcon(
                        month.categoryOf(income.categoryId)?.icon,
                      ),
                      color: AppColors.verdigris,
                      title:
                          month.categoryOf(income.categoryId)?.name ??
                          'Ingreso',
                      subtitle: [
                        Formats.date(income.shownDate),
                        if (income.detail?.isNotEmpty == true) income.detail!,
                        if (names[income.receivedBy] != null)
                          'cobró ${names[income.receivedBy]}',
                      ].join(' · '),
                      value: Formats.money(income.amount, income.currency),
                      isIncome: true,
                      pending: income.isPending,
                    ),
                  ),
                ],
                TextButton(
                  onPressed: () =>
                      showQuickAddSheet(context, startIncome: true),
                  child: const Text('Agregar ingreso'),
                ),
              ],
            ),
          );
        }
        final expenses = month.recentExpenses;

        return Column(
          children: [
            _SummaryCard(data: month),
            const SizedBox(height: 14),
            if (expenses.isEmpty)
              const SoftCard(
                padding: EdgeInsets.zero,
                child: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Todavía no hay gastos',
                  message:
                      'Tocá el botón + para cargar el primero. Podés poner '
                      'monto, categoría, quién pagó y una fecha.',
                ),
              )
            else
              SoftCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < expenses.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          indent: 68,
                          color: AppColors.hairline,
                        ),
                      _DismissibleExpense(
                        expense: expenses[i],
                        category: month.categoryOf(expenses[i].categoryId),
                        paidByName: names[expenses[i].paidBy],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DismissibleExpense extends ConsumerWidget {
  const _DismissibleExpense({
    required this.expense,
    required this.category,
    required this.paidByName,
  });

  final Expense expense;
  final Category? category;
  final String? paidByName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = [
      Formats.date(expense.shownDate),
      if (expense.detail != null) expense.detail!,
      if (paidByName != null) 'pagó $paidByName',
    ].join(' · ');

    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.burntPeach,
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final confirmed = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('¿Eliminar este gasto?'),
                content: const Text(
                  'Se borra del mes. Si fue un error, lo podés volver a cargar.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Eliminar'),
                  ),
                ],
              ),
            ) ??
            false;
        if (!confirmed || !context.mounted) return false;

        final messenger = ScaffoldMessenger.of(context);
        try {
          await ref.read(movementActionsProvider).deleteExpense(expense.id);
          messenger.showSnackBar(
            const SnackBar(content: Text('Gasto eliminado')),
          );
          return true;
        } catch (_) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('No se pudo eliminar el gasto. Probá de nuevo.'),
            ),
          );
          return false;
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showEditExpenseSheet(context, expense),
        child: MovementTile(
          icon: categoryIcon(category?.icon),
          color: categoryColor(category?.color) ?? AppColors.verdigris,
          title: category?.name ?? 'Sin categoría',
          subtitle: subtitle,
          value: Formats.money(expense.amount, expense.currency),
          pending: expense.isPending,
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final MonthData data;

  @override
  Widget build(BuildContext context) {
    final count = data.expenses.length;
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MiniLabel('Total del mes'),
                    const SizedBox(height: 4),
                    Text(
                      Formats.ars(data.expensesArs),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 38,
                child: VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.hairline,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const MiniLabel('Movimientos'),
                      const SizedBox(height: 4),
                      Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (data.expensesUsd > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${Formats.usd(data.expensesUsd)} en dólares, sin convertir',
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const SoftCard(
      padding: EdgeInsets.symmetric(vertical: 46),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.rose,
      borderColor: AppColors.rose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'No pudimos traer los gastos',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Fijate la conexión y volvé a intentar.',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}

class _Projection extends ConsumerWidget {
  const _Projection({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(projectionProvider(Formats.periodKey(month)));

    return async.when(
      loading: () => const SoftCard(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              SizedBox(height: 12),
              Text(
                'Calculando proyección...',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
      error: (error, stack) => SoftCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.burntPeach,
              size: 32,
            ),
            const SizedBox(height: 8),
            const Text(
              'No pudimos calcular la proyección.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Revisá tu conexión e intentá nuevamente.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () =>
                  ref.invalidate(projectionProvider(Formats.periodKey(month))),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
      data: (data) {
        final positive = data.difference >= 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SoftCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MiniLabel(
                          'Proyección ${Formats.month(data.month)}',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => showIncomeSheet(context, data),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text(
                          'Ajustar ingreso',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formats.ars(data.total),
                    style: textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.2,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Fijos + tarjeta + variables promedio',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                  const SizedBox(height: 18),
                  _ProjectionRow(
                    icon: Icons.home_outlined,
                    color: AppColors.charcoal,
                    background: AppColors.blueTint,
                    title: 'Gastos fijos',
                    caption: 'Alquiler, internet, servicios, gimnasio…',
                    value: Formats.ars(data.fixedTotal),
                  ),
                  _ProjectionRow(
                    icon: Icons.credit_card_outlined,
                    color: AppColors.burntPeach,
                    background: AppColors.peach,
                    title: 'Tarjeta',
                    caption: 'Cuotas ya comprometidas con sellos',
                    value: Formats.ars(data.cardTotal),
                  ),
                  _ProjectionRow(
                    icon: Icons.shopping_basket_outlined,
                    color: const Color(0xFFB98B26),
                    background: AppColors.sand,
                    title: 'Variables',
                    caption: 'Promedio de los últimos 3 meses',
                    value: Formats.ars(data.variableTotal),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: AppColors.hairline),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ingresos esperados',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              data.incomeIsEstimate
                                  ? 'Promedio de los últimos 3 meses'
                                  : 'Cargado a mano',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Formats.ars(data.incomeExpected),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: positive ? AppColors.mint : AppColors.peach,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          positive
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          size: 18,
                          color: positive
                              ? AppColors.verdigris
                              : AppColors.burntPeach,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            positive ? 'Te quedaría' : 'Te faltaría',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: positive
                                  ? AppColors.charcoal
                                  : AppColors.burntPeach,
                            ),
                          ),
                        ),
                        Text(
                          Formats.ars(data.difference.abs()),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: positive
                                ? AppColors.verdigris
                                : AppColors.burntPeach,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (data.fixedLines.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionTitle('Detalle de gastos fijos'),
              SoftCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    for (var i = 0; i < data.fixedLines.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, indent: 20, endIndent: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                data.fixedLines[i].name,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              Formats.ars(data.fixedLines[i].amount),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (data.variableLines.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionTitle('Detalle variables (promedio 3 meses)'),
              SoftCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    for (var i = 0; i < data.variableLines.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, indent: 20, endIndent: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                data.variableLines[i].name,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              Formats.ars(data.variableLines[i].amount),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SoftCard(
              color: AppColors.sand,
              borderColor: AppColors.sand,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleIcon(
                    icon: Icons.lightbulb_outline,
                    color: Color(0xFFB98B26),
                    background: Colors.white70,
                    size: 38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'La proyección suma los gastos fijos del hogar, las cuotas de tarjeta y el promedio de los últimos tres meses de gastos variables. Podés ajustar el ingreso esperado en cualquier momento.',
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12.5,
                        height: 1.45,
                        color: AppColors.ink.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProjectionRow extends StatelessWidget {
  const _ProjectionRow({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.caption,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String caption;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleIcon(icon: icon, color: color, background: background),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  caption,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
