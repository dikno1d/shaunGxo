import 'package:flutter/material.dart';

import '../widgets/ui.dart';
import 'earn_screen.dart';
import 'home_screen.dart';
import 'market_screen.dart';
import 'profile_screen.dart';
import 'wallet_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _openTab(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onTab: _openTab),
      const EarnScreen(),
      const WalletScreen(),
      const MarketScreen(),
      const ProfileScreen(),
    ];

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: AppBottomBar(
          index: _index,
          dark: _index == 1,
          onChanged: _openTab,
        ),
      ),
    );
  }
}
