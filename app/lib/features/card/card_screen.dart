import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/card.dart';
import 'add_purchase_sheet.dart';
import 'card_providers.dart';

class CardScreen extends ConsumerStatefulWidget {
  const CardScreen({super.key, this.initialMonth});

  /// Sólo para pruebas; en la app arranca en el mes actual.
  final DateTime? initialMonth;

  @override
  ConsumerState<CardScreen> createState() => _CardScreenState();
}

class _CardScreenState extends ConsumerState<CardScreen> {
  late DateTime _month = Formats.monthStart(
    widget.initialMonth ?? DateTime.now(),
  );

  void _shiftMonth(int delta) {
    setState(() => _month = Formats.addMonths(_month, delta));
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(cardSnapshotProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        children: [
          const ScreenHeader(
            title: 'Tarjeta',
            subtitle: 'Cuotas, resumen y sellos',
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              MonthSelector(
                month: _month,
                onPrevious: () => _shiftMonth(-1),
                onNext: () => _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          snapshot.when(
            loading: () => const _LoadingCard(),
            error: (error, stack) => _ErrorCard(
              onRetry: () => ref.invalidate(cardSnapshotProvider),
            ),
            data: (data) => _CardBody(month: _month, snapshot: data),
          ),
          const SizedBox(height: 20),
          const _HowItWorks(),
        ],
      ),
    );
  }
}

class _CardBody extends ConsumerWidget {
  const _CardBody({required this.month, required this.snapshot});

  final DateTime month;
  final CardSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = snapshot.summaryFor(month);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StatementCard(month: month, summary: summary),
        const SizedBox(height: 26),
        SectionTitle(
          'Compras en cuotas',
          trailing: TextButton.icon(
            onPressed: () => showAddPurchaseSheet(context),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Agregar', style: TextStyle(fontSize: 12.5)),
          ),
        ),
        if (snapshot.purchases.isEmpty)
          const SoftCard(
            padding: EdgeInsets.zero,
            child: EmptyState(
              icon: Icons.credit_card_off_outlined,
              title: 'Sin compras cargadas',
              message:
                  'Cuando cargues una compra en cuotas vas a ver la matriz '
                  'producto por mes y el total del resumen.',
            ),
          )
        else
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < snapshot.purchases.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: AppColors.hairline,
                    ),
                  _PurchaseTile(
                    purchase: snapshot.purchases[i],
                    month: month,
                  ),
                ],
              ],
            ),
          ),
        if (snapshot.purchases.isNotEmpty) ...[
          const SizedBox(height: 26),
          const SectionTitle('Cuotas por mes'),
          _Matrix(month: month, snapshot: snapshot),
        ],
      ],
    );
  }
}

class _StatementCard extends ConsumerWidget {
  const _StatementCard({required this.month, required this.summary});

  final DateTime month;
  final CardMonthSummary summary;

  Future<void> _pay(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Pagar resumen de ${Formats.monthShort(month)}'),
        content: Text(
          'Se registra un gasto de ${Formats.ars(summary.total)} en la '
          'categoría Tarjeta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Pagar'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(cardActionsProvider).payStatement(month);
      messenger.showSnackBar(
        const SnackBar(content: Text('Resumen pagado')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se pudo registrar el pago. Probá de nuevo.'),
        ),
      );
    }
  }

  Future<void> _undo(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Deshacer pago'),
        content: const Text(
          'Se borra el gasto que se cargó al pagar este resumen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Deshacer'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(cardActionsProvider).undoStatement(month);
      messenger.showSnackBar(
        const SnackBar(content: Text('Pago deshecho')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo deshacer. Probá de nuevo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            right: -30,
            top: -40,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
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
                    Expanded(
                      child: MiniLabel(
                        'Resumen de ${Formats.monthShort(month).toLowerCase()}',
                        color: Colors.white70,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: summary.isPaid
                            ? AppColors.verdigris.withValues(alpha: 0.28)
                            : Colors.white.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        summary.isPaid ? 'Pagado' : 'Sin pagar',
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
                  Formats.ars(summary.total),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summary.isPaid ? 'Total del resumen' : 'Total a pagar este mes',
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
                        child: _StatementMetric(
                          label: 'Subtotal',
                          value: Formats.ars(summary.subtotal),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      Expanded(
                        child: _StatementMetric(
                          label: 'Sellos 1,2%',
                          value: Formats.ars(summary.stampTax),
                        ),
                      ),
                    ],
                  ),
                ),
                if (summary.isPaid) ...[
                  const SizedBox(height: 14),
                  Text(
                    summary.paidOn == null
                        ? 'Pagado ${Formats.ars(summary.paidAmount ?? 0)} según el Excel'
                        : 'Pagado ${Formats.ars(summary.paidAmount ?? 0)} '
                            'el ${Formats.date(summary.paidOn!)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11.5,
                    ),
                  ),
                  if (summary.isDifferent) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Ojo: el resumen calculado da ${Formats.ars(summary.total)}.',
                      style: TextStyle(
                        color: AppColors.tuscanSun.withValues(alpha: 0.95),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (summary.canUndo)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _undo(context, ref),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                          padding: const EdgeInsets.only(top: 6),
                          minimumSize: const Size(0, 32),
                        ),
                        child: const Text(
                          'Deshacer pago',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                ] else if (summary.total > 0) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton(
                      onPressed: () => _pay(context, ref),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.charcoal,
                      ),
                      child: const Text('Pagar resumen'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatementMetric extends StatelessWidget {
  const _StatementMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Column(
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
      ),
    );
  }
}

class _PurchaseTile extends ConsumerWidget {
  const _PurchaseTile({required this.purchase, required this.month});

  final CardPurchase purchase;
  final DateTime month;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Eliminar ${purchase.product}'),
        content: const Text(
          'Se borran sus cuotas de la matriz. Los resúmenes ya pagados no '
          'se tocan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(cardActionsProvider).deletePurchase(purchase.id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Compra eliminada')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo eliminar. Probá de nuevo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = purchase.amountFor(month);
    final subtitle = purchase.isPendingTotal
        ? '${purchase.installments} cuotas · total pendiente de completar'
        : '${purchase.installments} '
            '${purchase.installments == 1 ? 'cuota' : 'cuotas'} de '
            '${Formats.ars(purchase.installmentAmount ?? 0)}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      child: Row(
        children: [
          CircleIcon(
            icon: Icons.credit_card_rounded,
            color: AppColors.charcoal,
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  purchase.product,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formats.ars(current > 0 ? current : (purchase.totalAmount ?? 0)),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              Text(
                current > 0 ? 'este mes' : 'total',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          PopupMenuButton<String>(
            tooltip: 'Opciones',
            icon: const Icon(Icons.more_vert_rounded, size: 19),
            onSelected: (value) {
              if (value == 'delete') _delete(context, ref);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'delete',
                child: Text('Eliminar compra'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Matrix extends StatelessWidget {
  const _Matrix({required this.month, required this.snapshot});

  final DateTime month;
  final CardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final last = lastCardPeriod(snapshot);
    final count = (last == null ? 6 : monthsBetween(month, last) + 1)
        .clamp(6, 12)
        .toInt();
    final months = matrixMonths(month, count: count);

    return SoftCard(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 38,
          dataRowMinHeight: 34,
          dataRowMaxHeight: 40,
          columnSpacing: 18,
          horizontalMargin: 10,
          headingTextStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
          dataTextStyle: const TextStyle(
            fontSize: 11.5,
            color: AppColors.ink,
          ),
          columns: [
            const DataColumn(label: Text('Producto')),
            for (final item in months)
              DataColumn(label: Text(_monthColumn(item))),
          ],
          rows: [
            for (final purchase in snapshot.purchases)
              DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 92,
                      child: Text(
                        purchase.product,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  for (final item in months)
                    DataCell(
                      Text(
                        purchase.amountFor(item) > 0
                            ? _compact(purchase.amountFor(item))
                            : '—',
                        style: TextStyle(
                          color: purchase.amountFor(item) > 0
                              ? AppColors.ink
                              : AppColors.muted.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                ],
              ),
            for (final row in _totals(months))
              DataRow(
                cells: [
                  DataCell(
                    Text(
                      row.$1,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: row.$3,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  for (final value in row.$2)
                    DataCell(
                      Text(
                        value,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: row.$3,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  List<(String, List<String>, Color)> _totals(List<DateTime> months) {
    final subtotal = <String>[];
    final stamp = <String>[];
    final total = <String>[];
    for (final item in months) {
      final summary = snapshot.summaryFor(item);
      subtotal.add(_compact(summary.subtotal));
      stamp.add(_compact(summary.stampTax));
      total.add(_compact(summary.total));
    }
    return [
      ('Subtotal', subtotal, AppColors.muted),
      ('Sellos', stamp, AppColors.muted),
      ('Total', total, AppColors.charcoal),
    ];
  }

  static String _monthColumn(DateTime value) {
    final short = Formats.monthShort(value);
    final label = short.length > 3 ? short.substring(0, 3) : short;
    return '$label ${(value.year % 100).toString().padLeft(2, '0')}';
  }

  static String _compact(double value) {
    if (value <= 0) return '—';
    if (value >= 1000000) {
      return '\$ ${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '\$ ${(value / 1000).round()}k';
    }
    return '\$ ${value.round()}';
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const SoftCard(
      child: SizedBox(
        height: 120,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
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
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.muted),
          const SizedBox(height: 8),
          const Text(
            'No pudimos cargar la tarjeta.',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (
        Icons.add_card_outlined,
        'Cargá la compra',
        'Producto, total, cuotas y en qué mes empieza.',
      ),
      (
        Icons.table_chart_outlined,
        'Mirá la matriz',
        'Cada cuota cae en su mes, con subtotal y sellos.',
      ),
      (
        Icons.check_circle_outline,
        'Pagá el resumen',
        'Se registra un único gasto en la categoría Tarjeta.',
      ),
    ];

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleIcon(
                icon: Icons.info_outline,
                color: AppColors.verdigris,
                size: 34,
              ),
              SizedBox(width: 10),
              Text(
                'Cómo funciona',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(steps[i].$1, size: 18, color: AppColors.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        steps[i].$2,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        steps[i].$3,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
