import 'package:flutter/material.dart';

import '../data/app_state.dart';

class KnrThemeToggleButton extends StatelessWidget {
  const KnrThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appState.themeModeNotifier,
      builder: (context, themeMode, _) {
        final isDark = themeMode == ThemeMode.dark;

        return IconButton(
          tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
          onPressed: appState.toggleThemeMode,
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            color: isDark ? const Color(0xFFFFC857) : Colors.white,
          ),
        );
      },
    );
  }
}
