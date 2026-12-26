import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/app_state.dart';
import 'screens/intro/introduction_screen.dart';
import 'screens/main_shell.dart';

void main() {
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