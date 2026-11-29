import '../../core/format/formats.dart';

/// Una cuenta del hogar: banco, billetera o efectivo.
class Account {
  const Account({
    required this.id,
    required this.name,
    this.ownerLabel,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String? ownerLabel;
  final int sortOrder;

  String get groupLabel => ownerLabel ?? 'Compartido';

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'] as String,
      name: map['name'] as String,
      ownerLabel: map['owner_label'] as String?,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Cuentas de un mismo grupo (Lara, Jero o Compartido).
class AccountGroup {
  const AccountGroup({
    required this.label,
    required this.accounts,
    required this.total,
  });

  final String label;
  final List<Account> accounts;
  final double total;
}

/// Foto real de la plata del hogar al cerrar un mes.
class CheckPoint {
  const CheckPoint({
    required this.month,
    required this.accounts,
    required this.balances,
  });

  final DateTime month;
  final List<Account> accounts;

  /// `accountId` -> saldo cargado.
  final Map<String, double> balances;

  double? balanceOf(String accountId) => balances[accountId];

  double get total =>
      balances.values.fold(0.0, (sum, value) => sum + value);

  int get filledCount => balances.length;

  List<AccountGroup> get groups {
    final result = <AccountGroup>[];
    final labels = <String>[];
    for (final account in accounts) {
      if (!labels.contains(account.groupLabel)) {
        labels.add(account.groupLabel);
      }
    }
    for (final label in labels) {
      final members =
          accounts.where((account) => account.groupLabel == label).toList();
      final total = members.fold(
        0.0,
        (sum, account) => sum + (balances[account.id] ?? 0),
      );
      result.add(
        AccountGroup(label: label, accounts: members, total: total),
      );
    }
    return result;
  }

  static String periodOf(DateTime month) =>
      '${Formats.periodKey(month)}-01';
}
