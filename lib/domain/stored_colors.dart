import 'dart:ui' show Color;

/// The colours saved in Firestore for members, boards and activity entries.
///
/// Documents hold these exact ints, so a value must never change. They are
/// identities, not paint: widgets draw them through `displayColor`
/// (theme/identity_colors.dart), which maps each one to a Grid swatch. The
/// names date from the app's first design.
abstract final class StoredColors {
  static const primary = Color(0xFF5B45E0);
  static const primaryLight = Color(0xFF8E79FF);
  static const priorityLow = Color(0xFF2F9E8F);
  static const priorityLowAlt = Color(0xFF3B9E77);
  static const priorityMedium = Color(0xFFD98B12);
  static const priorityHigh = Color(0xFFE8613C);
  static const accentPink = Color(0xFFC2437F);
  static const accentOrange = Color(0xFFF2A184);
  static const accentAmberDeep = Color(0xFFDEA33C);
  static const success = Color(0xFF34C77B);
  static const textMutedLight = Color(0xFF6C6880);

  /// What a new account's colour is picked from.
  static const avatarPalette = [primary, priorityHigh, priorityLow, priorityMedium, accentPink];
}
