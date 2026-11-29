class Household {
  const Household({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.stampTaxRate,
  });

  final String id;
  final String name;
  final String inviteCode;
  final double stampTaxRate;

  factory Household.fromMap(Map<String, dynamic> map) {
    return Household(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? 'Hogarcito',
      inviteCode: (map['invite_code'] as String?) ?? '',
      stampTaxRate: (map['stamp_tax_rate'] as num?)?.toDouble() ?? 0.012,
    );
  }
}
