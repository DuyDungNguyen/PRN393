import 'package:flutter/material.dart';

import '../core/theme/learning_ui.dart';
import 'routes.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'E-Learning',
      theme: ThemeData(
        useMaterial3: false,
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
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: LearningPalette.dark,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onUnknownRoute: AppRoutes.onUnknownRoute,
    );
  }
}
