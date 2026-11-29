import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/projection.dart';
import 'projection_providers.dart';

/// Proyección del mes siguiente a partir de los datos del mes elegido.
class ProjectionCard extends ConsumerWidget {
  const ProjectionCard({super.key, required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(projectionProvider(Formats.periodKey(month)));
    final projection = async.asData?.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          'Próximo mes',
          trailing: projection == null
              ? null
              : TextButton(
                  onPressed: () => showIncomeSheet(context, projection),
                  child: const Text(
                    'Ajustar ingreso',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
        ),
        if (async.isLoading && projection == null)
          const SoftCard(
            child: SizedBox(
              height: 90,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            ),
          )
        else if (async.hasError && projection == null)
          SoftCard(
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'No pudimos calcular la proyección.',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(
                    projectionProvider(Formats.periodKey(month)),
                  ),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          )
        else if (projection != null)
          _ProjectionBody(data: projection),
      ],
    );
  }
}

class _ProjectionBody extends StatelessWidget {
  const _ProjectionBody({required this.data});

  final ProjectionData data;

  @override
  Widget build(BuildContext context) {
    final positive = data.difference >= 0;

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  Formats.month(data.month),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softSand,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Estimado',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            Formats.ars(data.total),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: AppColors.ink,
            ),
          ),
          const Text(
            'Fijos + tarjeta + variables',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          _Row(label: 'Fijos', value: data.fixedTotal),
          _Row(
            label: 'Tarjeta',
            value: data.cardTotal,
            caption: 'con sellos',
          ),
          _Row(
            label: 'Variables',
            value: data.variableTotal,
            caption: 'promedio 3 meses',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.hairline),
          ),
          _Row(
            label: 'Ingresos esperados',
            value: data.incomeExpected,
            caption: data.incomeIsEstimate ? 'promedio 3 meses' : 'cargado a mano',
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                  size: 17,
                  color: positive ? AppColors.verdigris : AppColors.burntPeach,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    positive ? 'Te quedaría' : 'Te faltaría',
                    style: TextStyle(
                      fontSize: 12.5,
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
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: positive ? AppColors.verdigris : AppColors.burntPeach,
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

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.caption});

  final String label;
  final double value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            Formats.ars(value),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showIncomeSheet(
  BuildContext context,
  ProjectionData projection,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _IncomeSheet(projection: projection),
  );
}

class _IncomeSheet extends ConsumerStatefulWidget {
  const _IncomeSheet({required this.projection});

  final ProjectionData projection;

  @override
  ConsumerState<_IncomeSheet> createState() => _IncomeSheetState();
}

class _IncomeSheetState extends ConsumerState<_IncomeSheet> {
  late final TextEditingController _amount;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: widget.projection.incomeIsEstimate
          ? ''
          : widget.projection.incomeExpected.round().toString(),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save({bool clear = false}) async {
    double? value;
    if (!clear) {
      value = Formats.parseAmount(_amount.text);
      if (value == null) {
        setState(() => _error = 'Poné un monto mayor a cero.');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await ref
          .read(projectionActionsProvider)
          .setExpectedIncome(widget.projection.month, value);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            clear ? 'Volvimos al promedio' : 'Ingreso esperado guardado',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar. Probá de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.ivory,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
                    'Ingreso esperado · ${Formats.month(widget.projection.month)}',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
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
            const SizedBox(height: 6),
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Monto',
                prefixText: '\$ ',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Si lo dejás vacío se usa el promedio de los últimos 3 meses.',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.burntPeach,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _saving ? null : () => _save(),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Guardar'),
              ),
            ),
            TextButton(
              onPressed: _saving ? null : () => _save(clear: true),
              child: const Text('Usar el promedio'),
            ),
          ],
        ),
      ),
    );
  }
}
