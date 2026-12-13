import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: const ShaunApp(),
    ),
  );
}

class ShaunApp extends StatefulWidget {
  const ShaunApp({super.key});

  @override
  State<ShaunApp> createState() => _ShaunAppState();
}

class _ShaunAppState extends State<ShaunApp> {
  bool _splashHeld = true;
  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();
    _holdTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _splashHeld = false);
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final showSplash = !state.booted || _splashHeld;
    final Widget home;
    if (showSplash) {
      home = const SplashScreen(key: ValueKey('splash'));
    } else if (state.loggedIn) {
      home = const AppShell(key: ValueKey('shell'));
    } else {
      home = const LoginScreen(key: ValueKey('login'));
    }

    return MaterialApp(
      title: 'Shaun',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: state.themeMode,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 480),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: home,
      ),
    );
  }
}
