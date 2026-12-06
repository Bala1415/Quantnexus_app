import 'package:material_ui/material_ui.dart';

class AppColors {
  // Brand colors from PROJECT_CONTEXT.md
  static const Color teal = Color(0xFF0A7C80);
  static const Color navy = Color(0xFF0E2F5A);
  static const Color lightBlue = Color(0xFFEAF4F8);
  static const Color lime = Color(0xFF8DC63F);
  static const Color limeDark = Color(0xFF8DC63F); // highlights
  static const Color border = Color(0xFFE1E6EE); // for BorderSide
  static const Color orange = Color(0xFFFFA500); // example orange
  static const Color navyOverlay = Color.fromRGBO(14, 47, 90, 0.55);
  static const Color white = Colors.white;
}

final ThemeData appTheme = ThemeData(
  primaryColor: AppColors.teal,
  scaffoldBackgroundColor: AppColors.white,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.teal,
    foregroundColor: Colors.white,
  ),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(color: Colors.black87),
  ),
);

final ThemeData quantnexsTheme = appTheme;
