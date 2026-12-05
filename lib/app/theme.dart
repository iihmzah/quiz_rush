import 'package:material_ui/material_ui.dart';

const _primary = Color(0xFF5B3DF5);
const _streak = Color(0xFFFFB020);
const _correct = Color(0xFF2EB872);
const _wrong = Color(0xFFE5484D);
const _surfaceLight = Color(0xFFF7F6FB);

/// Dark text used on correct / wrong / streak surfaces. White on these
/// colours fails WCAG AA contrast (e.g. 3.9:1 on the red).
const onStatusColor = Color(0xFF1B1B1F);

/// Our three game colours. The same hexes work in light and dark mode.
extension QuizColors on ColorScheme {
  Color get correct => _correct;
  Color get wrong => _wrong;
  Color get streak => _streak;
}

ThemeData lightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: _primary,
    brightness: Brightness.light,
  ).copyWith(primary: _primary, secondary: _streak, surface: _surfaceLight);
  return _build(scheme);
}

ThemeData darkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: _primary,
    brightness: Brightness.dark,
  );
  return _build(scheme);
}

ThemeData _build(ColorScheme scheme) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 36, fontWeight: FontWeight.w800),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
  );
}
