import 'package:material_ui/material_ui.dart';

const uiFont = 'PlusJakartaSans';
const docFont = 'SourceSerif4';

/// Colours that have no Material slot (design tokens).
class QuizColors extends ThemeExtension<QuizColors> {
  const QuizColors({
    required this.correct,
    required this.correctInk,
    required this.correctSurface,
    required this.correctBorder,
    required this.errorFill,
    required this.warn,
    required this.warnSurface,
    required this.primaryText,
    required this.tintBorder,
    required this.heroStart,
    required this.heroEnd,
    required this.pdf,
    required this.pdfSurface,
    required this.pptx,
    required this.pptxSurface,
    required this.doc,
    required this.docSurface,
    required this.txt,
    required this.txtSurface,
  });

  final Color correct,
      correctInk,
      correctSurface,
      correctBorder,
      errorFill,
      warn,
      warnSurface;
  final Color primaryText, tintBorder, heroStart, heroEnd;
  final Color pdf,
      pdfSurface,
      pptx,
      pptxSurface,
      doc,
      docSurface,
      txt,
      txtSurface;

  static const light = QuizColors(
    correct: Color(0xFF0F766E),
    correctInk: Color(0xFF0B5F58),
    correctSurface: Color(0xFFD8F5EE),
    correctBorder: Color(0xFF8FDACB),
    errorFill: Color(0xFFB42318),
    warn: Color(0xFF8A4B08),
    warnSurface: Color(0xFFFEF3DC),
    primaryText: Color(0xFF4F46E5),
    tintBorder: Color(0xFFCFCFF7),
    heroStart: Color(0xFF4338CA),
    heroEnd: Color(0xFF7C3AED),
    pdf: Color(0xFFB42318),
    pdfSurface: Color(0xFFFDECEA),
    pptx: Color(0xFF9A5200),
    pptxSurface: Color(0xFFFEF0DC),
    doc: Color(0xFF1D5FC4),
    docSurface: Color(0xFFE6F0FD),
    txt: Color(0xFF4B5565),
    txtSurface: Color(0xFFEDF0F4),
  );

  static const dark = QuizColors(
    correct: Color(0xFF2DD4BF),
    correctInk: Color(0xFF5EEAD4),
    correctSurface: Color(0xFF0F2F2B),
    correctBorder: Color(0xFF1C6B60),
    errorFill: Color(0xFFC7352A),
    warn: Color(0xFFF5C26B),
    warnSurface: Color(0xFF33260E),
    primaryText: Color(0xFFA8A4FF),
    tintBorder: Color(0xFF3E4090),
    heroStart: Color(0xFF2E2A8C),
    heroEnd: Color(0xFF5B2BB8),
    pdf: Color(0xFFFF9C93),
    pdfSurface: Color(0xFF3A1715),
    pptx: Color(0xFFF5C26B),
    pptxSurface: Color(0xFF33260E),
    doc: Color(0xFF8DB8FF),
    docSurface: Color(0xFF14284A),
    txt: Color(0xFFB8BECB),
    txtSurface: Color(0xFF262B36),
  );

  @override
  QuizColors copyWith() => this;

  @override
  QuizColors lerp(QuizColors? other, double t) =>
      t < .5 ? this : (other ?? this);
}

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF4F46E5),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFFE9E9FD),
  onPrimaryContainer: Color(0xFF312E81),
  secondary: Color(0xFF7C3AED),
  onSecondary: Colors.white,
  error: Color(0xFFB42318),
  onError: Colors.white,
  errorContainer: Color(0xFFFDECEA),
  onErrorContainer: Color(0xFFB42318),
  surface: Color(0xFFF6F6FB),
  onSurface: Color(0xFF17172B),
  onSurfaceVariant: Color(0xFF54546E),
  surfaceContainerLowest: Colors.white,
  surfaceContainerHighest: Color(0xFFEFEFF8),
  outline: Color(0xFF8A8AA6),
  outlineVariant: Color(0xFFDCDCEA),
  inverseSurface: Color(0xFF23243B),
  onInverseSurface: Color(0xFFF3F3FB),
);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF5B52EE),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFF262860),
  onPrimaryContainer: Color(0xFFC4C1FF),
  secondary: Color(0xFF8B5CF6),
  onSecondary: Colors.white,
  error: Color(0xFFFF9C93),
  onError: Color(0xFF3A1715),
  errorContainer: Color(0xFF3A1715),
  onErrorContainer: Color(0xFFFF9C93),
  surface: Color(0xFF0E0F1C),
  onSurface: Color(0xFFECECFA),
  onSurfaceVariant: Color(0xFFA9ABC8),
  surfaceContainerLowest: Color(0xFF171829),
  surfaceContainerHighest: Color(0xFF1E2036),
  outline: Color(0xFF6E7094),
  outlineVariant: Color(0xFF2D2F4D),
  inverseSurface: Color(0xFFECECFA),
  onInverseSurface: Color(0xFF17182B),
);

TextStyle _t(
  double size,
  double line,
  FontWeight weight, [
  double spacing = 0,
]) => TextStyle(
  fontFamily: uiFont,
  fontSize: size,
  height: line / size,
  fontWeight: weight,
  letterSpacing: spacing,
);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final cs = dark ? _darkScheme : _lightScheme;
  final qc = dark ? QuizColors.dark : QuizColors.light;
  final text = TextTheme(
    headlineLarge: _t(28, 36, FontWeight.w800, -.56),
    headlineSmall: _t(22, 30, FontWeight.w800, -.33),
    titleLarge: _t(19, 26, FontWeight.w800, -.2),
    titleMedium: _t(17, 24, FontWeight.w700),
    titleSmall: _t(15, 22, FontWeight.w700),
    bodyLarge: _t(15, 22, FontWeight.w400),
    bodyMedium: _t(13, 19, FontWeight.w400),
    labelLarge: _t(15, 20, FontWeight.w700),
    labelSmall: _t(11.5, 16, FontWeight.w600),
  ).apply(bodyColor: cs.onSurface, displayColor: cs.onSurface);

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: w),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    fontFamily: uiFont,
    textTheme: text,
    extensions: [qc],
    scaffoldBackgroundColor: cs.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: text.labelLarge,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: qc.primaryText,
        textStyle: text.labelLarge,
        side: BorderSide(color: qc.primaryText, width: 1.5),
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: qc.primaryText,
        textStyle: text.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cs.surfaceContainerLowest,
      contentPadding: const EdgeInsets.all(14),
      errorMaxLines: 3,
      border: border(cs.outline, 1.5),
      enabledBorder: border(cs.outline, 1.5),
      focusedBorder: border(cs.primary, 2.5),
      errorBorder: border(cs.error, 1.5),
      focusedErrorBorder: border(cs.error, 2.5),
    ),
  );
}

/// Serif styles used for quiz content.
TextStyle questionStyle(BuildContext c) => TextStyle(
  fontFamily: docFont,
  fontSize: 17,
  height: 26 / 17,
  fontWeight: FontWeight.w600,
  color: Theme.of(c).colorScheme.onSurface,
);
TextStyle optionStyle(BuildContext c) => TextStyle(
  fontFamily: docFont,
  fontSize: 15.5,
  height: 22 / 15.5,
  color: Theme.of(c).colorScheme.onSurface,
);

extension ThemeShortcuts on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
  QuizColors get qc => Theme.of(this).extension<QuizColors>()!;
}
