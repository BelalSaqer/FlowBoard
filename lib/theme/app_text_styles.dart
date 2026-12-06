import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// FlowBoard type, direction "Grid".
///
/// IBM Plex Sans Condensed 700 for titles and column names; IBM Plex Sans
/// 400/600 for everything else. Sentence case everywhere: no uppercase
/// micro-labels and no letter-spaced monospace.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _display({
    required double fontSize,
    double? height,
    double? letterSpacing,
    Color? color,
  }) => GoogleFonts.ibmPlexSansCondensed(
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    height: height,
    letterSpacing: letterSpacing,
    color: color,
  );

  static TextStyle _ui({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double? height,
    Color? color,
  }) => GoogleFonts.ibmPlexSans(
    fontSize: fontSize,
    fontWeight: fontWeight,
    height: height,
    color: color,
  );

  // ---- Condensed (titles) ------------------------------------------------

  /// Page title on desktop ("Mobile App v2", "Boards", "Sign in" hero).
  static TextStyle display({Color? color}) =>
      _display(fontSize: 42, height: 1.05, letterSpacing: -1, color: color);

  /// Page title on phone ("Boards"), sheet title.
  static TextStyle title({Color? color}) =>
      _display(fontSize: 28, height: 1.15, letterSpacing: -0.4, color: color);

  /// Title in a phone app bar ("Mobile App v2").
  static TextStyle appBarTitle({Color? color}) =>
      _display(fontSize: 22, height: 1.2, letterSpacing: -0.3, color: color);

  /// Section title inside a page ("Description", "Comments").
  static TextStyle heading({Color? color}) =>
      _display(fontSize: 20, height: 1.2, letterSpacing: -0.2, color: color);

  /// Column names and the wordmark-sized labels.
  static TextStyle column({Color? color}) =>
      _display(fontSize: 17, height: 1.2, color: color);

  /// The FlowBoard wordmark.
  static TextStyle wordmark({Color? color}) =>
      _display(fontSize: 21, height: 1, letterSpacing: -0.3, color: color);

  // ---- Plex Sans (interface) ---------------------------------------------

  /// Card titles.
  static TextStyle cardTitle({Color? color}) =>
      _ui(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.35, color: color);

  static TextStyle bodyLarge({Color? color}) =>
      _ui(fontSize: 15, height: 1.45, color: color);

  static TextStyle body({Color? color}) =>
      _ui(fontSize: 14, height: 1.45, color: color);

  static TextStyle bodyStrong({Color? color}) =>
      _ui(fontSize: 14, fontWeight: FontWeight.w600, height: 1.45, color: color);

  static TextStyle small({Color? color}) =>
      _ui(fontSize: 13, height: 1.45, color: color);

  static TextStyle smallStrong({Color? color}) =>
      _ui(fontSize: 13, fontWeight: FontWeight.w600, height: 1.45, color: color);

  /// Descriptions on cards (13.5, two lines).
  static TextStyle description({Color? color}) =>
      _ui(fontSize: 13.5, height: 1.5, color: color);

  /// Table headers, nav labels, captions.
  static TextStyle caption({Color? color}) =>
      _ui(fontSize: 12, fontWeight: FontWeight.w600, height: 1.35, color: color);

  /// Button labels.
  static TextStyle button({Color? color}) =>
      _ui(fontSize: 14, fontWeight: FontWeight.w600, height: 1.2, color: color);

  /// Count badges (Inbox 3).
  static TextStyle badge({Color? color}) =>
      _ui(fontSize: 11, fontWeight: FontWeight.w700, height: 1, color: color);

  // ---- Legacy names, removed in the cleanup commit -----------------------
  // Mapped onto Plex so nothing draws in the old fonts in the meantime.

  static TextStyle h1({Color? color}) => title(color: color);
  static TextStyle h2({Color? color}) => heading(color: color).copyWith(fontSize: 22);
  static TextStyle h3({Color? color}) => heading(color: color);
  static TextStyle bodySmall({Color? color}) => small(color: color);
  static TextStyle bodySemibold({Color? color}) => bodyStrong(color: color);
  static TextStyle metaMedium({Color? color}) => small(color: color);
  static TextStyle meta({Color? color}) => caption(color: color);
  static TextStyle metaSmall({Color? color}) => caption(color: color);
  static TextStyle metaTiny({Color? color}) => caption(color: color).copyWith(fontSize: 11);
}
