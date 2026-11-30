import 'package:flutter/material.dart';
import 'package:oman_agri/core/coming_soon.dart';
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// المرشد: the smart advisor, human consultations, lab tests and the
/// agricultural library (SPEC §10). Built in phases 3 and 4.
class AdvisorScreen extends StatelessWidget {
  const AdvisorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabPage(
      header: TerraceHeader(title: l10n.advisorTitle, subtitle: l10n.advisorSubtitle, seed: 7),
      children: [
        ComingSoonCard(
          icon: Icons.forum_outlined,
          title: l10n.advisorComingTitle,
          points: [l10n.advisorPoint1, l10n.advisorPoint2, l10n.advisorPoint3],
          phase: l10n.comingInPhase(3),
        ),
      ],
    );
  }
}
