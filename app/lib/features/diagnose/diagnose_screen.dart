import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/diagnose/pest_library.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// شخّص: the pest and disease library (phase 3.1) now; photo diagnosis
/// (SPEC §9) goes to an engineer until the 3.2 accuracy gate is passed.
class DiagnoseScreen extends ConsumerWidget {
  const DiagnoseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final crops = snap == null ? const [] : cropsWithPests(snap);
    return TabPage(
      header: TerraceHeader(title: l10n.diagnoseTitle, subtitle: l10n.diagnoseSubtitle, seed: 6),
      children: [
        Card(
          key: const ValueKey('diag-library'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.menu_book_outlined),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.plTitle, style: Theme.of(context).textTheme.titleMedium)),
              ]),
              const SizedBox(height: 6),
              Text(l10n.plLibraryCard, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 12),
              if (crops.isEmpty)
                Text(l10n.plEmpty)
              else
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in crops)
                    ActionChip(
                      key: ValueKey('diag-crop-${c.id}'),
                      label: Text(c.localizedName(loc)),
                      onPressed: () => context.push('/pests?crop=${c.id}'),
                    ),
                ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          key: const ValueKey('diag-ask'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.photo_camera_outlined),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.csDiagnoseCard, style: Theme.of(context).textTheme.titleMedium)),
              ]),
              const SizedBox(height: 6),
              Text(l10n.csDiagnoseCardSub, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('diag-ask-btn'),
                onPressed: () => context.push('/consult/new?topic=diagnosis'),
                icon: const Icon(Icons.support_agent_outlined),
                label: Text(l10n.csEntryAsk),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}
