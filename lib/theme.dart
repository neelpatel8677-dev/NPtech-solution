import 'package:material_ui/material_ui.dart';

/// Brand palette for the app.
const Color kBrand = Color(0xFF2F5BEA);
const Color kBrandDark = Color(0xFF1B3FA8);
const Color kAccent = Color(0xFF00B39F);

const String kAppName = 'Student Management System';
const String kAppVersion = '1.0.0';
const String kBuildStamp = 'v1.0.0 · build 2026-12-14';

ThemeData buildAppTheme(Brightness brightness) {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: kBrand,
    brightness: brightness,
  );
  final bool light = brightness == Brightness.light;
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor:
        light ? const Color(0xFFF4F6FB) : const Color(0xFF10131A),
    visualDensity: VisualDensity.standard,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: light ? Colors.white : const Color(0xFF1B1F29),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
    ),
  );
}
