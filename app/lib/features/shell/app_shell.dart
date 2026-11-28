import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// Tabs carry their own terrace header; the shell only holds the bottom bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: TerraceNavBar(
        index: shell.currentIndex,
        onSelect: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        items: [
          (Icons.eco_outlined, Icons.eco, l10n.tabHome),
          (Icons.map_outlined, Icons.map, l10n.tabMap),
          (Icons.calendar_month_outlined, Icons.calendar_month, l10n.tabCalendar),
          (Icons.agriculture_outlined, Icons.agriculture, l10n.tabFarm),
          (Icons.storefront_outlined, Icons.storefront, l10n.tabStore),
        ],
      ),
    );
  }
}
