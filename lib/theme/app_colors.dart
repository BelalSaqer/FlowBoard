import 'package:flutter/material.dart';

/// FlowBoard colour tokens, direction "Grid".
///
/// Both themes share the same token names, so every screen switches between
/// light and dark by swapping values. Read them with [AppColors.of].
///
/// Signal is only ever a fill for the single main action on a screen, with
/// [onSignal] (black) text on it. It is never used for text or outlines.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Page background, top bar, sheets.
  final Color canvas;

  /// Column lanes, inputs, image well.
  final Color lane;

  /// Task cards (raised surface in dark).
  final Color card;

  /// Dividers, table rules, progress track.
  final Color line;

  /// Button and input outlines, P3 tag, drag origin.
  final Color lineStrong;

  /// Primary text, P1 fill, active rule, checkbox.
  final Color ink;

  /// Secondary text, metadata, inactive nav.
  final Color muted;

  /// The single main action per screen.
  final Color signal;

  /// Label on Signal (always black).
  final Color onSignal;

  /// Overdue date and count, always with a clock icon.
  final Color overdue;

  /// Modal barrier behind sheets and panels.
  final Color scrim;

  /// Resting card shadow (light mode separates cards from lanes this way).
  final Color shadow;

  /// Shadow under a lifted (dragged) card, sheets and the FAB.
  final Color lift;

  const AppColors({
    required this.canvas,
    required this.lane,
    required this.card,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.muted,
    required this.signal,
    required this.onSignal,
    required this.overdue,
    required this.scrim,
    required this.shadow,
    required this.lift,
  });

  static const light = AppColors(
    canvas: Color(0xFFFFFFFF),
    lane: Color(0xFFF3F3F1),
    card: Color(0xFFFFFFFF),
    line: Color(0xFFE3E3DF),
    lineStrong: Color(0xFF8D8D87),
    ink: Color(0xFF111111),
    muted: Color(0xFF5F5F5B),
    signal: Color(0xFFD6F84C),
    onSignal: Color(0xFF111111),
    overdue: Color(0xFFB42318),
    scrim: Color(0x52111111),
    shadow: Color(0x14111111),
    lift: Color(0x38111111),
  );

  static const dark = AppColors(
    canvas: Color(0xFF0F0F0E),
    lane: Color(0xFF181817),
    card: Color(0xFF242422),
    line: Color(0xFF2E2E2B),
    lineStrong: Color(0xFF6B6B65),
    ink: Color(0xFFF2F2EE),
    muted: Color(0xFFA6A69F),
    signal: Color(0xFFD6F84C),
    onSignal: Color(0xFF111111),
    overdue: Color(0xFFFF8A75),
    scrim: Color(0x9E000000),
    shadow: Color(0x73000000),
    lift: Color(0x99000000),
  );

  /// The tokens for the current theme. Falls back on brightness when the
  /// surrounding theme was not built by AppTheme (bare MaterialApps in tests).
  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppColors copyWith({
    Color? canvas,
    Color? lane,
    Color? card,
    Color? line,
    Color? lineStrong,
    Color? ink,
    Color? muted,
    Color? signal,
    Color? onSignal,
    Color? overdue,
    Color? scrim,
    Color? shadow,
    Color? lift,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      lane: lane ?? this.lane,
      card: card ?? this.card,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      signal: signal ?? this.signal,
      onSignal: onSignal ?? this.onSignal,
      overdue: overdue ?? this.overdue,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
      lift: lift ?? this.lift,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      lane: Color.lerp(lane, other.lane, t)!,
      card: Color.lerp(card, other.card, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      signal: Color.lerp(signal, other.signal, t)!,
      onSignal: Color.lerp(onSignal, other.onSignal, t)!,
      overdue: Color.lerp(overdue, other.overdue, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      lift: Color.lerp(lift, other.lift, t)!,
    );
  }

  // ---------------------------------------------------------------------
  // Stored identity values. Member and board colours are saved to Firestore
  // as these exact ints by data/ and providers/, so the values must never
  // change. Do not draw them directly: pass them through `displayColor`
  // (theme/identity_colors.dart), which maps each to its Grid swatch.
  // ---------------------------------------------------------------------
  static const primary = Color(0xFF5B45E0);
  static const primaryLight = Color(0xFF8E79FF);
  static const priorityLow = Color(0xFF2F9E8F);
  static const priorityMedium = Color(0xFFD98B12);
  static const priorityHigh = Color(0xFFE8613C);
  static const accentPink = Color(0xFFC2437F);
  static const accentOrange = Color(0xFFF2A184);
  static const accentAmberDeep = Color(0xFFDEA33C);

  static const List<Color> avatarPalette = [
    primary,
    priorityHigh,
    priorityLow,
    priorityMedium,
    accentPink,
  ];

  // ---------------------------------------------------------------------
  // Legacy violet tokens, kept only while screens move to the Grid tokens.
  // Removed in the cleanup commit once nothing references them.
  // ---------------------------------------------------------------------
  static const primaryTint = Color(0xFFECE8FD);
  static const primaryTintSoft = Color(0xFFF0EEF8);
  static const textPrimaryLight = Color(0xFF171527);
  static const textSecondaryLight = Color(0xFF56526B);
  static const textMutedLight = Color(0xFF6C6880);
  static const textFaintLight = Color(0xFF8C88A8);
  static const textDisabledLight = Color(0xFFAEAABF);
  static const textPrimaryDark = Color(0xFFF3F2F8);
  static const textSecondaryDark = Color(0xFFC9C6D6);
  static const textMutedDark = Color(0xFFAEAABF);
  static const bgLight = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFF6F5FA);
  static const surfaceAltLight = Color(0xFFF3F2F8);
  static const borderLight = Color(0x1A171527);
  static const bgDark = Color(0xFF0E0D14);
  static const surfaceDark = Color(0xFF191821);
  static const surfaceAltDark = Color(0xFF201F2A);
  static const cardDark = Color(0xFF262046);
  static const borderDark = Color(0x1AFFFFFF);
  static const priorityLowAlt = Color(0xFF3B9E77);
  static const priorityLowBg = Color(0xFFE4F0E9);
  static const priorityLowText = Color(0xFF3B7659);
  static const priorityLowBgDark = Color(0x2D6FA88A);
  static const priorityLowTextDark = Color(0xFF8FC9AB);
  static const priorityMediumAlt = Color(0xFFE9BB5C);
  static const priorityMediumBg = Color(0xFFFBF0DA);
  static const priorityMediumText = Color(0xFF96690A);
  static const priorityMediumBgDark = Color(0x2DE3A008);
  static const priorityMediumTextDark = Color(0xFFE9BB5C);
  static const priorityHighAlt = Color(0xFFEC7A57);
  static const priorityHighBg = Color(0xFFFCE7DE);
  static const priorityHighText = Color(0xFFB14A22);
  static const priorityHighBgDark = Color(0x2DE8613C);
  static const priorityHighTextDark = Color(0xFFF2A184);
  static const success = Color(0xFF34C77B);
  static const successSoft = Color(0xFF8FC9AB);
}
