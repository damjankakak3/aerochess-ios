import 'package:flutter/material.dart';

/// Colours come from the board. Instrument Sans everywhere, Jersey 15 only on
/// clocks and result marks.
class AppTheme {
  AppTheme._();

  static const Color graphite = Color(0xFF111318); // matches native splash
  static const Color slate = Color(0xFF1B1D22);
  static const Color raised = Color(0xFF25282E);
  static const Color line = Color(0xFF2E3137);
  static const Color chalk = Color(0xFFECEDEF);
  static const Color muted = Color(0xFF9A9EA5);

  static const Color boardLight = Color(0xFFD7D9DC);
  static const Color boardDark = Color(0xFF797D83);
  static const Color lastMoveHighlight = Color(0x66F7EC63);
  static const Color selectedHighlight = Color(0x995B89BD);
  static const Color checkHighlight = Color(0x99E5484D);
  static const Color moveDot = Color(0x55000000);
  static const Color captureRing = Color(0x89000000);

  /// Last move, running clock and "your turn".
  static const Color signal = Color(0xFFE9DC6A);

  static const Color statusWin = Color(0xFF8FD3A0);
  static const Color statusLoss = Color(0xFFF2857D);
  static const Color statusWarn = signal;
  static const Color statusInfo = boardLight;

  static const String uiFont = 'InstrumentSans';
  static const String clockFont = 'Jersey15';

  /// Digits for clocks and scores.
  static TextStyle clock(double size, Color color) => TextStyle(
        fontFamily: clockFont,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: 1,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static const ColorScheme _scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: boardLight,
    onPrimary: graphite,
    primaryContainer: raised,
    onPrimaryContainer: chalk,
    secondary: Color(0xFFA6AAB1),
    onSecondary: graphite,
    secondaryContainer: Color(0xFF2A2D33),
    onSecondaryContainer: chalk,
    tertiary: signal,
    onTertiary: graphite,
    tertiaryContainer: Color(0xFF38351F),
    onTertiaryContainer: Color(0xFFF4ECA6),
    error: statusLoss,
    onError: graphite,
    errorContainer: Color(0xFF3A2020),
    onErrorContainer: Color(0xFFF7C4BF),
    surface: graphite,
    onSurface: chalk,
    onSurfaceVariant: muted,
    surfaceContainerLowest: Color(0xFF0C0D10),
    surfaceContainerLow: Color(0xFF16181C),
    surfaceContainer: slate,
    surfaceContainerHigh: Color(0xFF212429),
    surfaceContainerHighest: Color(0xFF2A2D33),
    outline: Color(0xFF4A4E55),
    outlineVariant: line,
    inverseSurface: chalk,
    onInverseSurface: graphite,
    inversePrimary: graphite,
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static TextTheme _textTheme(TextTheme base) {
    TextStyle? tight(TextStyle? s, double spacing, FontWeight weight) =>
        s?.copyWith(letterSpacing: spacing, fontWeight: weight);
    return base
        .copyWith(
          displayLarge: tight(base.displayLarge, -1.5, FontWeight.w600),
          displayMedium: tight(base.displayMedium, -1.2, FontWeight.w600),
          displaySmall: tight(base.displaySmall, -1.0, FontWeight.w600),
          headlineLarge: tight(base.headlineLarge, -0.8, FontWeight.w600),
          headlineMedium: tight(base.headlineMedium, -0.6, FontWeight.w600),
          headlineSmall: tight(base.headlineSmall, -0.4, FontWeight.w600),
          titleLarge: tight(base.titleLarge, -0.2, FontWeight.w600),
          titleMedium: tight(base.titleMedium, 0, FontWeight.w600),
          titleSmall: tight(base.titleSmall, 0, FontWeight.w600),
          bodyLarge: base.bodyLarge?.copyWith(letterSpacing: 0, height: 1.45),
          bodyMedium: base.bodyMedium?.copyWith(letterSpacing: 0, height: 1.45),
          bodySmall: base.bodySmall?.copyWith(letterSpacing: 0.1, height: 1.4),
          labelLarge: tight(base.labelLarge, 0, FontWeight.w600),
        )
        .apply(
          fontFamily: uiFont,
          bodyColor: chalk,
          displayColor: chalk,
        );
  }

  /// The game screen uses the stock Material 3 look, everything else uses
  /// [darkTheme].
  static ThemeData get gameTableTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF4285F4),
      brightness: Brightness.dark,
    );
    const label = TextStyle(
      fontFamily: uiFont,
      fontWeight: FontWeight.w600,
      fontSize: 15,
    );
    return darkTheme.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: label,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: label,
        ),
      ),
      textButtonTheme: const TextButtonThemeData(),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerHigh,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(showDragHandle: true),
      dialogTheme: const DialogThemeData(),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData get darkTheme {
    const scheme = _scheme;
    const radius14 = BorderRadius.all(Radius.circular(14));
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: uiFont,
    );
    final text = _textTheme(base.textTheme);

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: graphite,
      canvasColor: graphite,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(
            backgroundColor: graphite,
          ),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: graphite,
        foregroundColor: chalk,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      iconTheme: const IconThemeData(color: chalk),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: chalk),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: boardLight,
          foregroundColor: graphite,
          disabledBackgroundColor: raised,
          disabledForegroundColor: const Color(0xFF62666D),
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: const RoundedRectangleBorder(borderRadius: radius14),
          textStyle: const TextStyle(
            fontFamily: uiFont,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: chalk,
          minimumSize: const Size(64, 52),
          side: const BorderSide(color: Color(0xFF3A3E45)),
          shape: const RoundedRectangleBorder(borderRadius: radius14),
          textStyle: const TextStyle(
            fontFamily: uiFont,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: boardLight,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          textStyle: const TextStyle(
            fontFamily: uiFont,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: slate,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: slate,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        labelStyle: const TextStyle(color: muted),
        floatingLabelStyle: const TextStyle(color: boardLight),
        hintStyle: const TextStyle(color: Color(0xFF6B6F76)),
        border: const OutlineInputBorder(
          borderRadius: radius14,
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: radius14,
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: radius14,
          borderSide: BorderSide(color: boardLight, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius14,
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: chalk,
        selectionColor: Color(0x55D7D9DC),
        selectionHandleColor: boardLight,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        backgroundColor: slate,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFF4A4E55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: slate,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: muted),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: raised,
        contentTextStyle: text.bodyMedium?.copyWith(color: chalk),
        actionTextColor: boardLight,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: muted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: boardLight),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? graphite : muted),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? boardLight : raised),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? boardLight : line),
      ),
      tooltipTheme: const TooltipThemeData(
        decoration: BoxDecoration(
          color: raised,
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        textStyle: TextStyle(fontFamily: uiFont, color: chalk, fontSize: 12),
      ),
    );
  }
}
