/// Un producto de la lista de compras compartida del hogar.
class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    required this.bought,
    required this.createdAt,
    this.createdBy,
    this.updatedBy,
  });

  final String id;
  final String name;
  final bool bought;
  final DateTime createdAt;
  final String? createdBy;
  final String? updatedBy;

  factory ShoppingItem.fromMap(Map<String, dynamic> map) {
    return ShoppingItem(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      bought: (map['bought'] as bool?) ?? false,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      createdBy: map['created_by'] as String?,
      updatedBy: map['updated_by'] as String?,
    );
  }
}
