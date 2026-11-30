import 'package:flutter/material.dart';
import 'package:oman_agri/core/coming_soon.dart';
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// شخّص: photograph a plant, get the likely cause and a treatment plan
/// (SPEC §9). Built in phase 3; this tab holds its place.
class DiagnoseScreen extends StatelessWidget {
  const DiagnoseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabPage(
      header: TerraceHeader(title: l10n.diagnoseTitle, subtitle: l10n.diagnoseSubtitle, seed: 6),
      children: [
        ComingSoonCard(
          icon: Icons.photo_camera_outlined,
          title: l10n.diagnoseComingTitle,
          points: [l10n.diagnosePoint1, l10n.diagnosePoint2, l10n.diagnosePoint3],
          phase: l10n.comingInPhase(3),
        ),
      ],
    );
  }
}
