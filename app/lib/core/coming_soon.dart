import 'package:flutter/material.dart';
import 'package:oman_agri/core/theme.dart';

/// A section that is planned but not built yet: what it will do, and in which
/// phase of docs/PLAN.md it arrives. Honest about being empty.
class ComingSoonCard extends StatelessWidget {
  const ComingSoonCard({super.key, required this.icon, required this.title, required this.points, required this.phase});
  final IconData icon;
  final String title, phase;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: sectionDecoration(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: s.primaryContainer, shape: BoxShape.circle),
            child: Icon(icon, color: s.primary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
        ]),
        const SizedBox(height: 14),
        for (final p in points)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Icon(Icons.circle, size: 7, color: s.secondary),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(p, style: theme.textTheme.bodyLarge)),
            ]),
          ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: s.tertiaryContainer, borderRadius: BorderRadius.circular(20)),
          child: Text(phase, style: theme.textTheme.labelLarge?.copyWith(color: s.onTertiaryContainer)),
        ),
      ]),
    );
  }
}
