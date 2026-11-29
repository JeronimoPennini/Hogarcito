import 'package:material_ui/material_ui.dart';

/// Paleta del hogar. Definida una sola vez y usada desde el tema.
abstract final class AppColors {
  static const charcoal = Color(0xFF264653);
  static const verdigris = Color(0xFF2A9D8F);
  static const tuscanSun = Color(0xFFE9C46A);
  static const sandyBrown = Color(0xFFF4A261);
  static const burntPeach = Color(0xFFE76F51);

  static const ink = Color(0xFF20302F);
  static const muted = Color(0xFF7C8788);
  static const ivory = Color(0xFFFAF6EC);
  static const warmWhite = Color(0xFFFFFFFF);
  static const softSand = Color(0xFFF3EDE0);
  static const hairline = Color(0xFFECE5D6);

  /// Fondos pastel para tarjetas y chips.
  static const mint = Color(0xFFE3F1EA);
  static const blueTint = Color(0xFFE5EEF1);
  static const sand = Color(0xFFF9EFD3);
  static const peach = Color(0xFFFBE5D7);
  static const rose = Color(0xFFF8E2DC);

  static const positive = verdigris;
  static const negative = burntPeach;
  static const savings = tuscanSun;

  /// Colores disponibles para categorías, en orden de aparición.
  static const categoryPalette = <Color>[
    charcoal,
    verdigris,
    sandyBrown,
    tuscanSun,
    burntPeach,
    Color(0xFF8AB17D),
    Color(0xFF457B9D),
    Color(0xFFA05195),
  ];
}
