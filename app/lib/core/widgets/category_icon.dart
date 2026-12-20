import 'package:material_ui/material_ui.dart';

/// Colores disponibles para elegir al crear o editar una categoría.
const categoryColorOptions = <String>[
  '#2A9D8F',
  '#E76F51',
  '#E9C46A',
  '#264653',
  '#F4A261',
  '#457B9D',
  '#9B5DE5',
  '#6D6875',
];

/// Nombres de íconos disponibles para elegir al crear o editar una categoría.
const categoryIconOptions = <String>[
  'category',
  'home',
  'receipt_long',
  'school',
  'shopping_basket',
  'directions_car',
  'pets',
  'local_pharmacy',
  'local_bar',
  'celebration',
  'directions_bus',
  'flight',
  'handyman',
  'checkroom',
  'savings',
  'credit_card',
  'cleaning_services',
  'work',
  'account_balance',
  'person',
  'trending_up',
  'history',
  'paid',
  'account_balance_wallet',
];

/// Los íconos se guardan como nombre en Supabase. Si aparece uno nuevo,
/// cae en el genérico en vez de romper.
IconData categoryIcon(String? name) {
  switch (name) {
    case 'home':
      return Icons.home_rounded;
    case 'receipt_long':
      return Icons.receipt_long_rounded;
    case 'school':
      return Icons.school_rounded;
    case 'shopping_basket':
      return Icons.shopping_basket_rounded;
    case 'directions_car':
      return Icons.directions_car_rounded;
    case 'pets':
      return Icons.pets_rounded;
    case 'local_pharmacy':
      return Icons.local_pharmacy_rounded;
    case 'local_bar':
      return Icons.local_bar_rounded;
    case 'celebration':
      return Icons.celebration_rounded;
    case 'directions_bus':
      return Icons.directions_bus_rounded;
    case 'flight':
      return Icons.flight_rounded;
    case 'handyman':
      return Icons.handyman_rounded;
    case 'checkroom':
      return Icons.checkroom_rounded;
    case 'savings':
      return Icons.savings_rounded;
    case 'credit_card':
      return Icons.credit_card_rounded;
    case 'cleaning_services':
      return Icons.cleaning_services_rounded;
    case 'work':
      return Icons.work_rounded;
    case 'account_balance':
      return Icons.account_balance_rounded;
    case 'person':
      return Icons.person_rounded;
    case 'trending_up':
      return Icons.trending_up_rounded;
    case 'history':
      return Icons.history_rounded;
    case 'paid':
      return Icons.paid_rounded;
    case 'account_balance_wallet':
      return Icons.account_balance_wallet_rounded;
    default:
      return Icons.category_rounded;
  }
}

/// `#2A9D8F` -> Color. Devuelve null si el valor no es un hex válido.
Color? categoryColor(String? hex) {
  if (hex == null) return null;
  final clean = hex.replaceFirst('#', '');
  if (clean.length != 6) return null;
  final value = int.tryParse(clean, radix: 16);
  if (value == null) return null;
  return Color(0xFF000000 | value);
}
