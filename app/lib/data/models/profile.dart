class Profile {
  const Profile({
    required this.id,
    required this.displayName,
    this.householdId,
  });

  final String id;
  final String displayName;
  final String? householdId;

  bool get hasHousehold => householdId != null;

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      displayName: (map['display_name'] as String?) ?? '',
      householdId: map['household_id'] as String?,
    );
  }
}
