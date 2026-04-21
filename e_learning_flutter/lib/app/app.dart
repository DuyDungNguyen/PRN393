import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/learning_ui.dart';
import '../core/theme/theme_provider.dart';
import 'routes.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'E-Learning',
      themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onUnknownRoute: AppRoutes.onUnknownRoute,
    );
  }

  ThemeData _buildLightTheme() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.light,
      scaffoldBackgroundColor: LearningPalette.background,
      colorScheme: const ColorScheme.light(
        primary: LearningPalette.blue,
        secondary: LearningPalette.yellow,
        surface: Colors.white,
        onSurface: LearningPalette.dark,
        error: LearningPalette.danger,
      ),
      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: LearningPalette.dark,
            displayColor: LearningPalette.dark,
          ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: LearningPalette.blue,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: LearningPalette.dark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w900,
          color: LearningPalette.dark,
        ),
      ),
      dividerColor: LearningPalette.border,
      snackBarTheme: _snackBarTheme(Brightness.light),
    );
  }

  ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0F172A), // Slate 900
      colorScheme: const ColorScheme.dark(
        primary: LearningPalette.blue,
        secondary: LearningPalette.yellow,
        surface: Color(0xFF1E293B), // Slate 800
        onSurface: Colors.white,
        onSecondary: LearningPalette.dark,
        error: LearningPalette.danger,
      ),
      textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: const Color(0xFFF1F5F9), // Slate 100
            displayColor: Colors.white,
          ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: LearningPalette.blue,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
      dividerColor: const Color(0xFF334155),
      snackBarTheme: _snackBarTheme(Brightness.dark),
    );
  }

  SnackBarThemeData _snackBarTheme(Brightness brightness) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: brightness == Brightness.light ? LearningPalette.dark : const Color(0xFF334155),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
