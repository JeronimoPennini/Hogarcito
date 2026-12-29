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
import '../debts/debts_providers.dart';
import '../finance/finance_providers.dart';
import '../finance/quick_add_sheet.dart';
import '../projection/projection_card.dart';
import '../savings/savings_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.onSeeExpenses});

  final VoidCallback? onSeeExpenses;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  void _shiftMonth(int delta) {
    ref.read(selectedMonthProvider.notifier).shift(delta);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).asData?.value;
    final name = profile?.displayName ?? '';
    final month = ref.watch(selectedMonthProvider);
    final data = ref.watch(monthDataProvider).asData?.value;
    final loading = ref.watch(monthDataProvider).isLoading;
    final savings = ref.watch(savingsSnapshotProvider).asData?.value;
    final debts = ref.watch(debtsSnapshotProvider).asData?.value;
    final nextDebt = debts?.nextInstallment;
    final rate = savings?.rateFor(month);
    final monthSavingsArsNet = savings == null
        ? 0.0
        : savings.monthIn(month, 'ARS') - savings.monthOut(month, 'ARS');
    final monthSavingsUsdNet = savings == null
        ? 0.0
        : savings.monthIn(month, 'USD') - savings.monthOut(month, 'USD');
    final monthSavingsTotalArs =
        (data?.savingsArs ?? 0) +
        monthSavingsArsNet +
        (rate != null ? monthSavingsUsdNet * rate : 0.0);
    final monthSavingsCaption = (rate == null && monthSavingsUsdNet != 0)
        ? 'Más ${Formats.usd(monthSavingsUsdNet)}'
        : null;
    final debtValue = debts == null
        ? '—'
        : debts.pendingUsd > 0
        ? Formats.usd(debts.pendingUsd)
        : debts.pendingArs > 0
        ? Formats.ars(debts.pendingArs)
        : '\$ 0';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.charcoal, Color(0xFF1F5A57)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.cottage_rounded,
                  color: AppColors.tuscanSun,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nuestro hogar',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Finanzas compartidas',
                      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              _Avatar(name: name),
            ],
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: MonthSelector(
              month: month,
              onPrevious: () => _shiftMonth(-1),
              onNext: () => _shiftMonth(1),
            ),
          ),
          const SizedBox(height: 16),
          _BalanceCard(data: data, loading: loading),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Gastos',
                  value: Formats.ars(data?.expensesArs ?? 0),
                  icon: Icons.shopping_bag_outlined,
                  color: AppColors.burntPeach,
                  background: AppColors.peach,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  label: 'Ahorro del mes',
                  value: Formats.ars(monthSavingsTotalArs),
                  caption: monthSavingsCaption,
                  icon: Icons.savings_outlined,
                  color: const Color(0xFFB98B26),
                  background: AppColors.sand,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Ingresos',
                  value: Formats.ars(data?.incomesArs ?? 0),
                  icon: Icons.south_west_rounded,
                  color: AppColors.verdigris,
                  background: AppColors.mint,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  label: 'Deudas',
                  value: debtValue,
                  caption: nextDebt == null
                      ? 'Sin cuotas pendientes'
                      : 'Próxima: ${Formats.month(nextDebt.period)}',
                  icon: Icons.account_balance_outlined,
                  color: AppColors.charcoal,
                  background: AppColors.blueTint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          SectionTitle(
            'En qué gastamos',
            trailing: TextButton(
              onPressed: widget.onSeeExpenses,
              child: const Text('Ver todo', style: TextStyle(fontSize: 12.5)),
            ),
          ),
          _CategoryBreakdown(data: data),
          const SizedBox(height: 28),
          ProjectionCard(month: month),
          const SizedBox(height: 28),
          const SectionTitle('Últimos movimientos'),
          _RecentMovements(data: data),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.mint,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.warmWhite, width: 2),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.charcoal,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.data, required this.loading});

  final MonthData? data;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final hasMovements =
        data != null && (data!.expenses.isNotEmpty || data!.incomes.isNotEmpty);
    final balance = data?.balanceArs ?? 0;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.charcoal, Color(0xFF1B3A44)],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -60,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.verdigris.withValues(alpha: 0.16),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: MiniLabel(
                        'Nos queda este mes',
                        color: Colors.white70,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        loading
                            ? 'Cargando…'
                            : hasMovements
                            ? (balance >= 0 ? 'Van bien' : 'A revisar')
                            : 'Sin movimientos',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  Formats.ars(balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ingresos menos gastos del mes',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          label: 'Ingresos',
                          value: Formats.ars(data?.incomesArs ?? 0),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      Expanded(
                        child: _HeroMetric(
                          label: 'Gastos',
                          value: Formats.ars(data?.expensesArs ?? 0),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.data});

  final MonthData? data;

  @override
  Widget build(BuildContext context) {
    final all = _slices();
    final slices = all.where((s) => s.value > 0).toList();
    void showTotals() {
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: const Text('Gastos por categoría'),
                subtitle: Text(Formats.month(data!.month)),
                trailing: Text(Formats.ars(data!.expensesArs)),
              ),
              for (final slice in all)
                ListTile(
                  leading: Icon(Icons.circle, color: slice.color, size: 12),
                  title: Text(slice.label),
                  trailing: Text(Formats.ars(slice.value)),
                ),
            ],
          ),
        ),
      );
    }

    if (slices.isEmpty) {
      return SoftCard(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            InkWell(
              onTap: all.isEmpty ? null : showTotals,
              child: const _Donut(slices: [], total: 0),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Todavía no hay gastos',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Cuando cargues el primero vas a ver acá el reparto por '
                    'categoría del mes.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final total = slices.fold(0.0, (sum, slice) => sum + slice.value);
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              InkWell(
                onTap: showTotals,
                child: _Donut(slices: slices, total: total),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final slice in slices.take(4))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: slice.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                slice.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            Text(
                              '${(slice.value / total * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Slice> _slices() {
    final month = data;
    if (month == null) return const [];

    final totals = <String, double>{
      for (final category in month.categories)
        if (category.kind == 'expense') category.id: 0,
    };
    for (final expense in month.expenses.where((e) => e.isArs)) {
      final id = expense.categoryId;
      totals[id] = (totals[id] ?? 0) + expense.amount;
    }
    final result = totals.entries.map((entry) {
      final category = month.categoryOf(entry.key);
      return Slice(
        label: category?.name ?? 'Sin categoría',
        value: entry.value,
        color: categoryColor(category?.color) ?? AppColors.verdigris,
      );
    }).toList()..sort((a, b) => b.value.compareTo(a.value));
    return result;
  }
}

class Slice {
  const Slice({required this.label, required this.value, required this.color});

  final String label;
  final double value;
  final Color color;
}

class _Donut extends StatelessWidget {
  const _Donut({required this.slices, required this.total});

  final List<Slice> slices;
  final double total;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(104, 104),
            painter: _DonutPainter(slices: slices, total: total),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                Formats.ars(total),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                total > 0 ? 'Ver detalle' : 'sin gastos',
                style: const TextStyle(fontSize: 9.5, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices, required this.total});

  final List<Slice> slices;
  final double total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 7;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..color = const Color(0xFFEFE8D8)
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    if (total <= 0) return;

    // Arranca arriba y gira en sentido horario.
    var start = -1.5708;
    const gap = 0.06;
    for (final slice in slices) {
      final sweep = slice.value / total * 6.2832;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.butt
        ..color = slice.color;
      final adjusted = sweep > gap ? sweep - gap : sweep;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start + (sweep > gap ? gap / 2 : 0),
        adjusted,
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.total != total || oldDelegate.slices != slices;
  }
}

class _RecentMovements extends StatelessWidget {
  const _RecentMovements({required this.data});

  final MonthData? data;

  @override
  Widget build(BuildContext context) {
    final month = data;
    if (month == null || (month.expenses.isEmpty && month.incomes.isEmpty)) {
      return const SoftCard(
        padding: EdgeInsets.zero,
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Sin movimientos',
          message: 'Los gastos que cargues aparecen acá, del más nuevo al más viejo.',
        ),
      );
    }

    final movements = <_Movement>[
      for (final expense in month.expenses)
        _Movement(
          title: expense.detail?.isNotEmpty == true
              ? expense.detail!
              : (month.categoryOf(expense.categoryId)?.name ?? 'Gasto'),
          subtitle: [
            Formats.date(expense.shownDate),
            month.categoryOf(expense.categoryId)?.name ?? 'Sin categoría',
          ].join(' · '),
          value: Formats.money(expense.amount, expense.currency),
          date: expense.shownDate,
          icon: categoryIcon(month.categoryOf(expense.categoryId)?.icon),
          color:
              categoryColor(month.categoryOf(expense.categoryId)?.color) ??
              AppColors.verdigris,
        ),
      for (final income in month.incomes.where((i) => !i.isCarryover))
        _Movement(
          title: income.detail?.isNotEmpty == true
              ? income.detail!
              : (month.categoryOf(income.categoryId)?.name ?? 'Ingreso'),
          subtitle: [
            Formats.date(income.shownDate),
            month.categoryOf(income.categoryId)?.name ?? 'Ingreso',
          ].join(' · '),
          value: Formats.money(income.amount, income.currency),
          date: income.shownDate,
          icon: categoryIcon(month.categoryOf(income.categoryId)?.icon),
          color: AppColors.verdigris,
          income: income,
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));

    final visible = movements.take(5).toList();

    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, indent: 68, color: AppColors.hairline),
            InkWell(
              onTap: visible[i].income == null
                  ? null
                  : () => showQuickAddSheet(context, income: visible[i].income),
              child: MovementTile(
                icon: visible[i].icon,
                color: visible[i].color,
                title: visible[i].title,
                subtitle: visible[i].subtitle,
                value: visible[i].value,
                isIncome: visible[i].income != null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Movement {
  const _Movement({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.date,
    required this.icon,
    required this.color,
    this.income,
  });

  final String title;
  final String subtitle;
  final String value;
  final DateTime date;
  final IconData icon;
  final Color color;
  final Income? income;
}
