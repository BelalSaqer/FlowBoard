import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// FlowBoard type, direction "Grid".
///
/// IBM Plex Sans Condensed 700 for titles and column names; IBM Plex Sans
/// 400 to 700 for everything else. In Arabic all of it is IBM Plex Sans Arabic,
/// which has no condensed width. Sentence case everywhere: no uppercase
/// micro-labels and no letter-spaced monospace.
class AppTextStyles {
  AppTextStyles._();

  /// Whether the interface is in Arabic. Set at the start, and by `FlowBoardApp`
  /// before it builds the theme. Everything that shows text also depends on the
  /// theme, so it is rebuilt when this changes.
  static bool arabic = false;

  /// Loads the fonts of the first screen. On the web, Flutter downloads a
  /// fallback font from Google for letters drawn before theirs is there. A font
  /// that can't be loaded doesn't stop the app; `google_fonts` logs it.
  static Future<void> loadFonts() async {
    try {
      await GoogleFonts.pendingFonts([body(), cardTitle(), badge(), arabicLetter()]);
    } on Object {
      return;
    }
  }

  /// The "ع" that switches to Arabic, in the English interface too.
  static TextStyle arabicLetter() => GoogleFonts.ibmPlexSansArabic(textStyle: bodyStrong(), fontSize: 18);

  /// Plex Sans, or its Arabic sibling, over [base].
  static TextStyle plex(TextStyle? base) =>
      arabic ? GoogleFonts.ibmPlexSansArabic(textStyle: base) : GoogleFonts.ibmPlexSans(textStyle: base);

  /// [base] with every role in [plex].
  static TextTheme plexTheme(TextTheme base) =>
      arabic ? GoogleFonts.ibmPlexSansArabicTextTheme(base) : GoogleFonts.ibmPlexSansTextTheme(base);

  static TextStyle _display({required double fontSize, double? height, double? letterSpacing, Color? color}) => arabic
      // Arabic letters are joined, so any letter spacing tears or squeezes
      // them, and their marks need more room above and below.
      ? GoogleFonts.ibmPlexSansArabic(fontSize: fontSize, fontWeight: FontWeight.w700, height: 1.35, color: color)
      : _condensed(fontSize: fontSize, height: height, letterSpacing: letterSpacing, color: color);

  static TextStyle _condensed({required double fontSize, double? height, double? letterSpacing, Color? color}) =>
      TextStyle(
        fontFamily: 'IBM Plex Sans Condensed',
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
  }) => arabic
      ? GoogleFonts.ibmPlexSansArabic(
          fontSize: fontSize,
          fontWeight: fontWeight,
          height: height == null || height <= 1 ? height : height + 0.15,
          color: color,
        )
      : GoogleFonts.ibmPlexSans(fontSize: fontSize, fontWeight: fontWeight, height: height, color: color);

  // ---- Condensed (titles) ------------------------------------------------

  /// Page title on desktop ("Mobile App v2", "Boards", "Sign in" hero).
  static TextStyle display({Color? color, double fontSize = 42, double height = 1.05, double letterSpacing = -1}) =>
      _display(fontSize: fontSize, height: height, letterSpacing: letterSpacing, color: color);

  /// Page title on phone ("Boards"), sheet title.
  static TextStyle title({Color? color, double fontSize = 28, double height = 1.15, double letterSpacing = -0.4}) =>
      _display(fontSize: fontSize, height: height, letterSpacing: letterSpacing, color: color);

  /// Title in a phone app bar ("Mobile App v2").
  static TextStyle appBarTitle({Color? color}) =>
      _display(fontSize: 22, height: 1.2, letterSpacing: -0.3, color: color);

  /// Section title inside a page ("Description", "Comments").
  static TextStyle heading({Color? color}) => _display(fontSize: 20, height: 1.2, letterSpacing: -0.2, color: color);

  /// Column names and the wordmark-sized labels.
  static TextStyle column({Color? color}) => _display(fontSize: 17, height: 1.2, color: color);

  /// The name of the app, see `Wordmark`.
  static TextStyle wordmark({Color? color, double fontSize = 21}) =>
      _display(fontSize: fontSize, height: 1, letterSpacing: -0.3, color: color);

  // ---- Plex Sans (interface) ---------------------------------------------

  /// Card titles.
  static TextStyle cardTitle({Color? color}) =>
      _ui(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.35, color: color);

  static TextStyle bodyLarge({Color? color}) => _ui(fontSize: 15, height: 1.45, color: color);

  static TextStyle body({Color? color}) => _ui(fontSize: 14, height: 1.45, color: color);

  static TextStyle bodyStrong({Color? color}) =>
      _ui(fontSize: 14, fontWeight: FontWeight.w600, height: 1.45, color: color);

  static TextStyle small({Color? color}) => _ui(fontSize: 13, height: 1.45, color: color);

  static TextStyle smallStrong({Color? color}) =>
      _ui(fontSize: 13, fontWeight: FontWeight.w600, height: 1.45, color: color);

  /// Descriptions on cards (13.5, two lines).
  static TextStyle description({Color? color}) => _ui(fontSize: 13.5, height: 1.5, color: color);

  /// Table headers, nav labels, captions.
  static TextStyle caption({Color? color}) =>
      _ui(fontSize: 12, fontWeight: FontWeight.w600, height: 1.35, color: color);

  /// Button labels.
  static TextStyle button({Color? color}) => _ui(fontSize: 14, fontWeight: FontWeight.w600, height: 1.2, color: color);

  /// Count badges (Inbox 3).
  static TextStyle badge({Color? color}) => _ui(fontSize: 11, fontWeight: FontWeight.w700, height: 1, color: color);
}
