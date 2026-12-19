import 'package:flutter/painting.dart';

import '../l10n/l10n.dart';

/// Grid swatches used to draw member and board identity colours.
///
/// Firestore keeps the original colour ints (see `StoredColors`). Nothing is
/// migrated: the mapping happens only when drawing, so old and new documents
/// all render with the same muted Grid swatches.
class IdentitySwatches {
  IdentitySwatches._();

  static const green = Color(0xFF2F6F62);
  static const rust = Color(0xFFB5562F);
  static const ochre = Color(0xFF9A7A26);
  static const indigo = Color(0xFF6A6FA0);
  static const plum = Color(0xFF8E4F6E);
  static const clay = Color(0xFFA86A4E);
  static const olive = Color(0xFF6F7A3A);
  static const slate = Color(0xFF4F7390);
  static const moss = Color(0xFF4E7F55);
  static const stone = Color(0xFF6E6E68);

  static const all = [green, rust, ochre, indigo, plum, clay, olive, slate, moss, stone];
}

const Map<int, Color> _exact = {
  0xFF5B45E0: IdentitySwatches.green, // StoredColors.primary
  0xFFE8613C: IdentitySwatches.rust, // StoredColors.priorityHigh
  0xFFD98B12: IdentitySwatches.ochre, // StoredColors.priorityMedium
  0xFF2F9E8F: IdentitySwatches.indigo, // StoredColors.priorityLow
  0xFFC2437F: IdentitySwatches.plum, // StoredColors.accentPink
  0xFFF2A184: IdentitySwatches.clay, // StoredColors.accentOrange
  0xFFDEA33C: IdentitySwatches.olive, // StoredColors.accentAmberDeep
  0xFF8E79FF: IdentitySwatches.slate, // StoredColors.primaryLight
  0xFF3B9E77: IdentitySwatches.moss, // old board palette green
  0xFF34C77B: IdentitySwatches.olive, // old success green (distinct from moss in the board palette)
  0xFF8C88A8: IdentitySwatches.stone, // old faint grey
  0xFF6C6880: IdentitySwatches.stone, // old muted grey
};

/// What screen readers call the swatch a stored colour is drawn with.
String colorName(AppLocalizations l10n, Color stored) => switch (displayColor(stored)) {
  IdentitySwatches.green => l10n.colorGreen,
  IdentitySwatches.rust => l10n.colorRust,
  IdentitySwatches.ochre => l10n.colorOchre,
  IdentitySwatches.indigo => l10n.colorIndigo,
  IdentitySwatches.plum => l10n.colorPlum,
  IdentitySwatches.clay => l10n.colorClay,
  IdentitySwatches.olive => l10n.colorOlive,
  IdentitySwatches.slate => l10n.colorSlate,
  IdentitySwatches.moss => l10n.colorMoss,
  _ => l10n.colorStone,
};

final Map<int, Color> _cache = {};

/// The Grid swatch to draw for a stored member or board colour.
///
/// Known stored values map exactly. Anything else (a colour picked in an
/// older build, a value from another client) goes to the swatch with the
/// nearest hue, and near-greys go to [IdentitySwatches.stone]. Grid swatches
/// themselves map to themselves.
Color displayColor(Color stored) {
  final key = stored.toARGB32() | 0xFF000000;
  final exact = _exact[key];
  if (exact != null) return exact;
  return _cache.putIfAbsent(key, () => _nearest(Color(key)));
}

Color _nearest(Color c) {
  for (final s in IdentitySwatches.all) {
    if (s.toARGB32() == c.toARGB32()) return s;
  }
  final hsl = HSLColor.fromColor(c);
  if (hsl.saturation < 0.15) return IdentitySwatches.stone;
  Color best = IdentitySwatches.green;
  var bestDist = double.infinity;
  for (final s in IdentitySwatches.all) {
    if (s == IdentitySwatches.stone) continue;
    final h = HSLColor.fromColor(s).hue;
    final d = (hsl.hue - h).abs();
    final dist = d > 180 ? 360 - d : d;
    if (dist < bestDist) {
      bestDist = dist;
      best = s;
    }
  }
  return best;
}
