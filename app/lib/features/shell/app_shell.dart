import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/motion.dart';
import 'package:oman_agri/core/scene_photo.dart';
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
      backgroundColor: Colors.transparent,
      // Pages scroll on under the frosted bar.
      extendBody: true,
      // The tab's photograph, blurred, sits behind everything; cards float on it.
      body: Stack(fit: StackFit.expand, children: [
        SceneBackdrop(seed: shell.currentIndex),
        _TabFade(index: shell.currentIndex, child: shell),
      ]),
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

/// Switching tabs: the new tab fades up from 98.5% instead of cutting.
/// Tabs change tens of times a day, so this stays short (200 ms).
class _TabFade extends StatefulWidget {
  const _TabFade({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 200), value: 1);
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Motion.easeOut);

  @override
  void didUpdateWidget(_TabFade old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !Motion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.35, end: 1.0).animate(_a),
        child: ScaleTransition(scale: Tween(begin: 0.985, end: 1.0).animate(_a), child: widget.child),
      );
}
