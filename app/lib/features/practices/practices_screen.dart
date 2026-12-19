import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/draft_banner.dart';
import 'package:oman_agri/features/crops/ui/source_button.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// Icon for each practice kind (data/schema.py PRACTICE_KINDS).
IconData practiceIcon(String kind) => switch (kind) {
  'oasis_layers' => Icons.park_outlined,
  'intercropping' => Icons.view_week_outlined,
  'rotation' => Icons.autorenew,
  'companion' => Icons.local_florist_outlined,
  'hydroponics' => Icons.water_drop_outlined,
  _ => Icons.lightbulb_outline,
};

/// «حلول مبتكرة»: intercropping, crops under palms, rotation, companion plants
/// and soilless culture. Each card says what it is, why it helps and what to
/// watch for, with its source. Words only: no quantities are given here.
class PracticesScreen extends ConsumerWidget {
  const PracticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final items = snap?.practices ?? const <InnovativePractice>[];
    return Scaffold(
      appBar: AppBar(title: Text(l.ipTitle)),
      body: Column(
        children: [
          const DraftBanner(),
          Expanded(
            child: snap == null
                ? Padding(padding: const EdgeInsets.all(24), child: Text(l.loading))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      Text(l.ipIntro, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        Text(l.ipEmpty, key: const ValueKey('ip-empty'), style: theme.textTheme.bodyLarge)
                      else
                        for (final p in items) _PracticeCard(practice: p, snapshot: snap),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard({required this.practice, required this.snapshot});
  final InnovativePractice practice;
  final KnowledgeSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final loc = Localizations.localeOf(context);
    final lang = loc.languageCode;
    final p = practice;
    final crops = [
      for (final id in p.cropIds)
        if (snapshot.crops.where((c) => c.id == id).firstOrNull case final c?) lang == 'ar' ? c.nameAr : c.nameEn,
    ];
    Widget section(IconData icon, Color color, String title, String body) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(color: color)),
                const SizedBox(height: 2),
                Text(body, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
    return Card(
      key: ValueKey('ip-${p.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Icon(practiceIcon(p.kind)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(p.title(lang), style: theme.textTheme.titleMedium)),
                SourceButton(sourceId: p.meta.sourceId, page: p.meta.sourcePage),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(p.summary(lang), style: theme.textTheme.bodyLarge),
            ),
            if (p.benefits(lang) case final b?) section(Icons.check_circle_outline, scheme.primary, l.ipBenefits, b),
            if (p.cautions(lang) case final c?) section(Icons.warning_amber_rounded, scheme.error, l.ipCautions, c),
            if (crops.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final c in crops) Chip(label: Text(c), visualDensity: VisualDensity.compact)],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
