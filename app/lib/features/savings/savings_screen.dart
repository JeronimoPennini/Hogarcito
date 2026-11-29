import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/money_dialog.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/checkpoint.dart';
import '../../data/models/debts.dart';
import '../../data/models/finance.dart';
import '../../data/models/savings.dart';
import '../auth/auth_providers.dart';
import '../checkpoint/checkpoint_providers.dart';
import '../debts/debts_add_sheet.dart';
import '../debts/debts_providers.dart';
import '../finance/finance_providers.dart';
import 'savings_add_sheet.dart';
import 'savings_providers.dart';

class SavingsScreen extends ConsumerStatefulWidget {
  const SavingsScreen({super.key});

  @override
  ConsumerState<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends ConsumerState<SavingsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
        children: [
          const ScreenHeader(
            title: 'Ahorros y deudas',
            subtitle: 'Lo que guardamos, lo que debemos y la foto real',
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: MonthSelector(
              month: month,
              onPrevious: () => ref
                  .read(selectedMonthProvider.notifier)
                  .shift(-1),
              onNext: () => ref.read(selectedMonthProvider.notifier).shift(1),
            ),
          ),
          const SizedBox(height: 14),
          PillTabs(
            selected: _tab,
            labels: const ['Ahorros', 'Deudas', 'Check Point'],
            onChanged: (value) => setState(() => _tab = value),
          ),
          const SizedBox(height: 20),
          if (_tab == 0)
            const _SavingsTab()
          else if (_tab == 1)
            const _DebtsTab()
          else
            const _CheckPointTab(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ahorros
// ---------------------------------------------------------------------------

class _SavingsTab extends ConsumerWidget {
  const _SavingsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(savingsSnapshotProvider);
    return async.when(
      loading: () => const _LoadingCard(text: 'Cargando ahorros…'),
      error: (_, _) => const _ErrorCard(
        text: 'No se pudieron cargar los ahorros. Probá de nuevo en un rato.',
      ),
      data: (snapshot) => _SavingsBody(snapshot: snapshot),
    );
  }
}

class _SavingsBody extends ConsumerWidget {
  const _SavingsBody({required this.snapshot});

  final SavingsSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final rate = snapshot.rateFor(month);
    final usdInArs = snapshot.usdInArs(month);
    final movements = snapshot.forMonth(month);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? const <Category>[];
    final members = ref.watch(membersProvider).asData?.value ?? const [];

    Future<void> editRate() async {
      final result = await showMoneyDialog(
        context,
        title: 'Dólar de ${Formats.month(month)}',
        label: 'Cotización',
        helper: 'Se usa sólo para mostrar cuánto valen los dólares guardados.',
        initial: rate,
        allowClear: rate != null,
        confirmLabel: 'Guardar',
      );
      if (result == null) return;
      await ref
          .read(savingsActionsProvider)
          .setRate(month, result.cleared ? null : result.amount);
    }

    String instrumentName(SavingsMovement movement) {
      for (final category in categories) {
        if (category.id == movement.instrumentCategoryId) return category.name;
      }
      return 'Ahorro';
    }

    String? contributorName(String? id) {
      if (id == null) return null;
      for (final member in members) {
        if (member.id == id) return member.displayName;
      }
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SoftCard(
          color: AppColors.mint,
          borderColor: AppColors.mint,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const MiniLabel('Ahorros del hogar'),
                        const SizedBox(height: 6),
                        Text(
                          Formats.ars(snapshot.arsBalance),
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${Formats.usd(snapshot.usdBalance)} en dólares',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const CircleIcon(
                    icon: Icons.savings,
                    color: AppColors.verdigris,
                    background: Colors.white,
                    size: 56,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.66),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MiniLabel('Dólar · ${Formats.month(month)}'),
                          const SizedBox(height: 3),
                          Text(
                            rate == null ? 'Sin cargar' : Formats.usd(rate),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: editRate,
                      child: Text(
                        rate == null ? 'Cargar' : 'Cambiar',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              if (usdInArs != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Los dólares equivalen a ${Formats.ars(usdInArs)} a esa '
                  'cotización.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'En pesos',
                value: Formats.ars(snapshot.arsBalance),
                icon: Icons.payments_outlined,
                color: AppColors.charcoal,
                background: AppColors.blueTint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                label: 'En dólares',
                value: Formats.usd(snapshot.usdBalance),
                icon: Icons.attach_money,
                color: const Color(0xFFB98B26),
                background: AppColors.sand,
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        SectionTitle(
          'Aportes de ${Formats.month(month)}',
          trailing: TextButton.icon(
            onPressed: () => showSavingsAddSheet(context),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Sumar', style: TextStyle(fontSize: 12.5)),
          ),
        ),
        if (movements.isEmpty)
          const SoftCard(
            padding: EdgeInsets.zero,
            child: EmptyState(
              icon: Icons.savings_outlined,
              title: 'Sin aportes este mes',
              message:
                  'Cargá lo que guardaron en pesos o en dólares y queda en el '
                  'total del hogar.',
            ),
          )
        else
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < movements.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 62),
                  _MovementRow(
                    movement: movements[i],
                    title: instrumentName(movements[i]),
                    subtitle: [
                      Formats.date(movements[i].shownDate),
                      if (contributorName(movements[i].contributorId) != null)
                        contributorName(movements[i].contributorId)!,
                      if (movements[i].notes?.isNotEmpty == true)
                        movements[i].notes!,
                    ].join(' · '),
                    onDelete: () => _deleteMovement(
                      context,
                      ref,
                      movements[i],
                      instrumentName(movements[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _deleteMovement(
    BuildContext context,
    WidgetRef ref,
    SavingsMovement movement,
    String instrument,
  ) async {
    final ok = await _confirm(
      context,
      title: '¿Eliminar este aporte?',
      message:
          '$instrument · ${Formats.money(movement.amount, movement.currency)}. '
          'Deja de contar en el total.',
      confirmLabel: 'Eliminar',
    );
    if (!ok) return;
    await ref.read(savingsActionsProvider).deleteMovement(movement.id);
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({
    required this.movement,
    required this.title,
    required this.subtitle,
    required this.onDelete,
  });

  final SavingsMovement movement;
  final String title;
  final String subtitle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final positive = movement.isIn;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(
        children: [
          CircleIcon(
            icon: positive ? Icons.savings_rounded : Icons.north_east_rounded,
            color: positive ? AppColors.verdigris : AppColors.burntPeach,
            background: positive ? AppColors.mint : AppColors.rose,
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
            '${positive ? '+' : '−'} '
            '${Formats.money(movement.amount, movement.currency)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: positive ? AppColors.verdigris : AppColors.burntPeach,
            ),
          ),
          IconButton(
            tooltip: 'Eliminar',
            onPressed: onDelete,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 16),
            color: AppColors.muted,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Deudas
// ---------------------------------------------------------------------------

class _DebtsTab extends ConsumerWidget {
  const _DebtsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(debtsSnapshotProvider);
    return async.when(
      loading: () => const _LoadingCard(text: 'Cargando deudas…'),
      error: (_, _) => const _ErrorCard(
        text: 'No se pudieron cargar las deudas. Probá de nuevo en un rato.',
      ),
      data: (snapshot) => _DebtsBody(snapshot: snapshot),
    );
  }
}

class _DebtsBody extends ConsumerWidget {
  const _DebtsBody({required this.snapshot});

  final DebtsSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = snapshot.nextInstallment;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SoftCard(
          color: AppColors.peach,
          borderColor: AppColors.peach,
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MiniLabel('Deudas'),
                    const SizedBox(height: 6),
                    if (snapshot.debts.isEmpty)
                      const Text(
                        '\$ 0',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      )
                    else ...[
                      if (snapshot.pendingUsd > 0)
                        Text(
                          Formats.usd(snapshot.pendingUsd),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                        ),
                      if (snapshot.pendingArs > 0)
                        Text(
                          Formats.ars(snapshot.pendingArs),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                        ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      snapshot.debts.isEmpty
                          ? 'Sin cuotas pendientes'
                          : '${snapshot.paidCount} de '
                              '${snapshot.totalCount} cuotas pagadas',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    if (next != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Próxima: ${Formats.month(next.period)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const CircleIcon(
                icon: Icons.receipt_long,
                color: AppColors.burntPeach,
                background: Colors.white,
                size: 56,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SectionTitle(
          'Planes de pago',
          trailing: TextButton.icon(
            onPressed: () => showDebtAddSheet(context),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Nueva', style: TextStyle(fontSize: 12.5)),
          ),
        ),
        if (snapshot.debts.isEmpty)
          const SoftCard(
            padding: EdgeInsets.zero,
            child: EmptyState(
              icon: Icons.attach_money,
              title: 'Sin deudas cargadas',
              message:
                  'Cada deuda tiene su plan de cuotas. Podés marcarlas como '
                  'pagadas a medida que las vas pagando.',
            ),
          )
        else
          for (final debt in snapshot.debts)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DebtCard(debt: debt),
            ),
        const SizedBox(height: 4),
        SoftCard(
          color: AppColors.sand,
          borderColor: AppColors.sand,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleIcon(
                icon: Icons.info_outline,
                color: Color(0xFFB98B26),
                background: Colors.white70,
                size: 38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Las deudas en dólares se llevan en dólares, sin convertirlas. '
                  'Marcar una cuota como pagada no crea un gasto: si querés que '
                  'cuente en el mes, cargalo en Gastos.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
  }
}

class _DebtCard extends ConsumerWidget {
  const _DebtCard({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = debt.nextPending;

    Future<void> toggle(DebtInstallment installment) async {
      final paid = installment.isPaid;
      final ok = await _confirm(
        context,
        title: paid ? '¿Deshacer el pago?' : '¿Marcar como pagada?',
        message: paid
            ? 'La cuota de ${Formats.month(installment.period)} vuelve a quedar '
                'pendiente.'
            : '${Formats.month(installment.period)} · '
                '${Formats.money(installment.amount, debt.currency)}. No se '
                'crea un gasto.',
        confirmLabel: paid ? 'Deshacer' : 'Marcar pagada',
      );
      if (!ok) return;
      final actions = ref.read(debtActionsProvider);
      if (paid) {
        await actions.undoInstallment(installment);
      } else {
        await actions.payInstallment(installment);
      }
    }

    Future<void> delete() async {
      final ok = await _confirm(
        context,
        title: '¿Eliminar la deuda?',
        message: 'Se borra "${debt.name}" con su plan de cuotas.',
        confirmLabel: 'Eliminar',
      );
      if (!ok) return;
      await ref.read(debtActionsProvider).deleteDebt(debt.id);
    }

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  debt.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softSand,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  debt.currency,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opciones',
                onSelected: (_) => delete(),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Eliminar deuda'),
                  ),
                ],
                icon: const Icon(Icons.more_horiz, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${Formats.money(debt.pendingTotal, debt.currency)} pendiente de '
            '${Formats.money(debt.originalAmount, debt.currency)}',
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: debt.progress,
              minHeight: 8,
              backgroundColor: AppColors.softSand,
              color: AppColors.burntPeach,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            next == null
                ? 'Deuda terminada · ${debt.paidCount} de '
                    '${debt.installments.length} cuotas pagadas'
                : '${debt.paidCount} de ${debt.installments.length} cuotas · '
                    'Próxima: ${Formats.month(next.period)}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final installment in debt.sortedInstallments)
                _InstallmentChip(
                  installment: installment,
                  currency: debt.currency,
                  onTap: () => toggle(installment),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InstallmentChip extends StatelessWidget {
  const _InstallmentChip({
    required this.installment,
    required this.currency,
    required this.onTap,
  });

  final DebtInstallment installment;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paid = installment.isPaid;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: paid ? AppColors.mint : AppColors.warmWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: paid ? AppColors.verdigris : AppColors.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              paid ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 13,
              color: paid ? AppColors.verdigris : AppColors.muted,
            ),
            const SizedBox(width: 5),
            Text(
              '${Formats.monthAbbr(installment.period)} · '
              '${Formats.money(installment.amount, currency)}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: paid ? AppColors.charcoal : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Check Point
// ---------------------------------------------------------------------------

class _CheckPointTab extends ConsumerWidget {
  const _CheckPointTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(checkPointProvider);
    return async.when(
      loading: () => const _LoadingCard(text: 'Cargando saldos…'),
      error: (_, _) => const _ErrorCard(
        text: 'No se pudieron cargar los saldos. Probá de nuevo en un rato.',
      ),
      data: (checkPoint) => _CheckPointBody(checkPoint: checkPoint),
    );
  }
}

class _CheckPointBody extends ConsumerWidget {
  const _CheckPointBody({required this.checkPoint});

  final CheckPoint checkPoint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = checkPoint.groups;
    final balances = checkPoint.balances;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SoftCard(
          color: AppColors.blueTint,
          borderColor: AppColors.blueTint,
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MiniLabel('Total real · ${Formats.month(checkPoint.month)}'),
                    const SizedBox(height: 6),
                    Text(
                      Formats.ars(checkPoint.total),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      checkPoint.filledCount == 0
                          ? 'Todavía no cargaste saldos'
                          : '${checkPoint.filledCount} de '
                              '${checkPoint.accounts.length} cuentas con saldo',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const CircleIcon(
                icon: Icons.account_balance_wallet,
                color: AppColors.charcoal,
                background: Colors.white,
                size: 56,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Cuentas'),
        if (groups.isEmpty)
          const SoftCard(
            padding: EdgeInsets.zero,
            child: EmptyState(
              icon: Icons.account_balance_outlined,
              title: 'Sin cuentas',
              message: 'Todavía no hay cuentas cargadas en el hogar.',
            ),
          )
        else
          for (final group in groups)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _GroupCard(
                group: group,
                month: checkPoint.month,
                balances: balances,
              ),
            ),
        const SizedBox(height: 6),
        SoftCard(
          color: AppColors.sand,
          borderColor: AppColors.sand,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleIcon(
                icon: Icons.center_focus_strong,
                color: Color(0xFFB98B26),
                background: Colors.white70,
                size: 38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'El Check Point es la foto real de la plata: lo que hay en '
                  'cada cuenta al cerrar el mes. Tocá una cuenta para cargar o '
                  'cambiar el saldo. Las cuentas sin saldo quedan sin cargar, '
                  'no se toman como cero.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
  }
}

class _GroupCard extends ConsumerWidget {
  const _GroupCard({
    required this.group,
    required this.month,
    required this.balances,
  });

  final AccountGroup group;
  final DateTime month;
  final Map<String, double> balances;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> edit(Account account, double? current) async {
      final result = await showMoneyDialog(
        context,
        title: account.name,
        label: 'Saldo al cerrar ${Formats.month(month)}',
        helper: group.label,
        initial: current,
        allowZero: true,
        allowClear: current != null,
        confirmLabel: 'Guardar',
      );
      if (result == null) return;
      await ref.read(checkPointActionsProvider).saveBalance(
            accountId: account.id,
            month: month,
            balance: result.cleared ? null : result.amount,
          );
    }

    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    group.label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                Text(
                  Formats.ars(group.total),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < group.accounts.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16),
            _AccountRow(
              account: group.accounts[i],
              balance: balances[group.accounts[i].id],
              onTap: () => edit(
                group.accounts[i],
                balances[group.accounts[i].id],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.balance,
    required this.onTap,
  });

  final Account account;
  final double? balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 11, 12, 11),
        child: Row(
          children: [
            Expanded(
              child: Text(
                account.name,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              balance == null ? 'Sin cargar' : Formats.ars(balance!),
              style: TextStyle(
                fontSize: 13,
                fontWeight: balance == null ? FontWeight.w500 : FontWeight.w700,
                color: balance == null ? AppColors.muted : AppColors.ink,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.edit_outlined,
              size: 15,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Comunes
// ---------------------------------------------------------------------------

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.rose,
      borderColor: AppColors.rose,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 20,
            color: AppColors.burntPeach,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
