import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/app_state.dart';
import 'screens/intro/introduction_screen.dart';
import 'screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.loadThemePreference();
  runApp(const KnrApp());
}

class KnrApp extends StatelessWidget {
  const KnrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KNR Dream Homes ERP',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => ValueListenableBuilder<ThemeMode>(
        valueListenable: appState.themeModeNotifier,
        builder: (context, themeMode, _) => Theme(
          data: themeMode == ThemeMode.dark ? buildDarkTheme() : buildTheme(),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: ListenableBuilder(
        listenable: appState,
        builder: (context, _) => appState.loggedIn
            ? const MainShell()
            : const IntroductionScreen(),
      ),
    );
  }
}

// This is a simple wrapper around ValueListenableBuilder to make it easier to use with our app state.

// This is a simple ListenableBuilder that listens to the appState and rebuilds the widget tree when the appState changes. It checks if the user is logged in and shows the MainShell if they are, or the IntroductionScreen if they are not.
//jknsrj njvf
