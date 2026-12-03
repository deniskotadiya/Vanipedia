import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_shell.dart';
import 'state/settings_controller.dart';
import 'theme.dart';

class VanipediaApp extends StatelessWidget {
  const VanipediaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final choice =
        context.select<SettingsController, AppThemeChoice>((s) => s.choice);
    final mode = switch (choice) {
      AppThemeChoice.system => ThemeMode.system,
      AppThemeChoice.dark => ThemeMode.dark,
      AppThemeChoice.light || AppThemeChoice.sepia => ThemeMode.light,
    };
    return MaterialApp(
      title: 'Vanipedia',
      debugShowCheckedModeBanner: false,
      theme: choice == AppThemeChoice.sepia ? AppThemes.sepia() : AppThemes.light(),
      darkTheme: AppThemes.dark(),
      themeMode: mode,
      home: const HomeShell(),
    );
  }
}
