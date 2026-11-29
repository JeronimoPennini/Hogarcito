/// Proyección del mes siguiente: fijos + tarjeta + variables.
class ProjectionLine {
  const ProjectionLine({required this.name, required this.amount});

  final String name;
  final double amount;
}

class ProjectionData {
  const ProjectionData({
    required this.month,
    required this.fixedLines,
    required this.cardSubtotal,
    required this.cardStampTax,
    required this.variableLines,
    required this.incomeExpected,
    this.incomeIsEstimate = false,
  });

  /// Mes que se está proyectando.
  final DateTime month;

  /// Gastos fijos cargados como plantilla (sin los que paga un tercero).
  final List<ProjectionLine> fixedLines;

  /// Cuotas de tarjeta del mes proyectado.
  final double cardSubtotal;
  final double cardStampTax;

  /// Promedio de los últimos tres meses por categoría variable.
  final List<ProjectionLine> variableLines;

  /// Ingreso esperado: cargado a mano o promedio de los últimos tres meses.
  final double incomeExpected;
  final bool incomeIsEstimate;

  double get fixedTotal =>
      fixedLines.fold(0.0, (sum, line) => sum + line.amount);

  double get cardTotal => cardSubtotal + cardStampTax;

  double get variableTotal =>
      variableLines.fold(0.0, (sum, line) => sum + line.amount);

  double get total => fixedTotal + cardTotal + variableTotal;

  /// Positivo = sobra plata; negativo = falta.
  double get difference => incomeExpected - total;
}
