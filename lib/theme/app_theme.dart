import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_metrics.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final c = isDark ? AppColors.dark : AppColors.light;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.signal,
      onPrimary: c.onSignal,
      secondary: c.ink,
      onSecondary: c.canvas,
      error: c.overdue,
      onError: c.canvas,
      surface: c.canvas,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      surfaceContainerLowest: c.card,
      surfaceContainerLow: c.lane,
      surfaceContainer: c.lane,
      surfaceContainerHigh: c.card,
      surfaceContainerHighest: c.card,
      outline: c.lineStrong,
      outlineVariant: c.line,
      shadow: c.shadow,
      scrim: c.scrim,
      inverseSurface: c.ink,
      onInverseSurface: c.canvas,
      surfaceTint: Colors.transparent,
    );

    final baseText = _plexTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    ).apply(bodyColor: c.ink, displayColor: c.ink);

    final radius = BorderRadius.circular(AppRadii.button);
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: color, width: width));

    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      dividerColor: c.line,
      extensions: [c],
      textTheme: baseText,
      splashFactory: InkRipple.splashFactory,
      highlightColor: c.ink.withValues(alpha: 0.04),
      splashColor: c.ink.withValues(alpha: 0.06),
      hoverColor: c.ink.withValues(alpha: 0.04),
      focusColor: c.ink.withValues(alpha: 0.08),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTextStyles.heading(color: c.ink),
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: c.ink, size: 22),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.signal,
          foregroundColor: c.onSignal,
          disabledBackgroundColor: c.line,
          disabledForegroundColor: c.muted,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: AppTextStyles.button(),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          side: BorderSide(color: c.lineStrong),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: AppTextStyles.button(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: AppTextStyles.button(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.canvas,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: AppTextStyles.body(color: c.muted),
        labelStyle: AppTextStyles.body(color: c.muted),
        border: inputBorder(c.lineStrong),
        enabledBorder: inputBorder(c.lineStrong),
        focusedBorder: inputBorder(c.ink, 2),
        errorBorder: inputBorder(c.overdue),
        focusedErrorBorder: inputBorder(c.overdue, 2),
        disabledBorder: inputBorder(c.line),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.ink,
        selectionColor: c.ink.withValues(alpha: 0.18),
        selectionHandleColor: c.ink,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(c.canvas),
        side: BorderSide(color: c.lineStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.tag)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.canvas : c.lineStrong,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : c.lane,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : c.lineStrong,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.ink,
        linearTrackColor: c.line,
        circularTrackColor: c.line,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sheet)),
        titleTextStyle: AppTextStyles.heading(color: c.ink),
        contentTextStyle: AppTextStyles.body(color: c.ink),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: c.scrim,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: c.lift,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: c.line),
        ),
        textStyle: AppTextStyles.body(color: c.ink),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: AppTextStyles.body(color: c.canvas),
        actionTextColor: c.signal,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(AppRadii.tag)),
        textStyle: AppTextStyles.small(color: c.canvas),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: c.canvas,
        headerForegroundColor: c.ink,
        todayBorder: BorderSide(color: c.ink),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.canvas : c.ink,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : Colors.transparent,
        ),
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.canvas : c.ink,
        ),
        todayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : Colors.transparent,
        ),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: c.ink),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: c.ink),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.ink : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.canvas : c.ink,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: c.lineStrong)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: radius)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.signal,
        foregroundColor: c.onSignal,
        elevation: 4,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.fab)),
        extendedTextStyle: AppTextStyles.button().copyWith(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }

  /// [base] with every role set in IBM Plex Sans. `google_fonts` has a helper
  /// for this, but it takes Flutter's built-in `TextTheme`, which is a
  /// different type from the one in `material_ui`.
  static TextTheme _plexTextTheme(TextTheme base) => TextTheme(
    displayLarge: GoogleFonts.ibmPlexSans(textStyle: base.displayLarge),
    displayMedium: GoogleFonts.ibmPlexSans(textStyle: base.displayMedium),
    displaySmall: GoogleFonts.ibmPlexSans(textStyle: base.displaySmall),
    headlineLarge: GoogleFonts.ibmPlexSans(textStyle: base.headlineLarge),
    headlineMedium: GoogleFonts.ibmPlexSans(textStyle: base.headlineMedium),
    headlineSmall: GoogleFonts.ibmPlexSans(textStyle: base.headlineSmall),
    titleLarge: GoogleFonts.ibmPlexSans(textStyle: base.titleLarge),
    titleMedium: GoogleFonts.ibmPlexSans(textStyle: base.titleMedium),
    titleSmall: GoogleFonts.ibmPlexSans(textStyle: base.titleSmall),
    bodyLarge: GoogleFonts.ibmPlexSans(textStyle: base.bodyLarge),
    bodyMedium: GoogleFonts.ibmPlexSans(textStyle: base.bodyMedium),
    bodySmall: GoogleFonts.ibmPlexSans(textStyle: base.bodySmall),
    labelLarge: GoogleFonts.ibmPlexSans(textStyle: base.labelLarge),
    labelMedium: GoogleFonts.ibmPlexSans(textStyle: base.labelMedium),
    labelSmall: GoogleFonts.ibmPlexSans(textStyle: base.labelSmall),
  );
}
