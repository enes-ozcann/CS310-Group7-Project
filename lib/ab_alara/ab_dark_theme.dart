import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'ab_theme.dart';
import 'step3/ab_theme_provider.dart';

// The application's single dark theme, paired with the existing appTheme.
final ThemeData appDarkTheme = appTheme.copyWith(
  brightness: Brightness.dark,

  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.teal,
    brightness: Brightness.dark,
  ),

  scaffoldBackgroundColor: const Color(0xFF121C26),

  appBarTheme: appTheme.appBarTheme.copyWith(
    backgroundColor: const Color(0xFF202F3D),
    foregroundColor: Colors.white,
    titleTextStyle: appTheme.appBarTheme.titleTextStyle?.copyWith(
      color: Colors.white,
    ),
  ),

  cardTheme: appTheme.cardTheme.copyWith(
    color: const Color(0xFF202F3D),
  ),

  inputDecorationTheme: appTheme.inputDecorationTheme.copyWith(
    fillColor: const Color(0xFF202F3D),
  ),

  bottomNavigationBarTheme:
  appTheme.bottomNavigationBarTheme.copyWith(
    backgroundColor: const Color(0xFF202F3D),
    unselectedItemColor: Colors.white70,
  ),

  textTheme: appTheme.textTheme.apply(
    bodyColor: Colors.white,
    displayColor: Colors.white,
  ),
);
class AbThemeToggle extends StatelessWidget {
  const AbThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: dark ? 'Switch to light mode' : 'Switch to dark mode',
      onPressed: () => context.read<AbThemeProvider>().toggle(
        Theme.of(context).brightness,
      ),
      icon: Icon(
        dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
      ),
    );
  }
}
