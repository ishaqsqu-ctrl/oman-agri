import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// Every element of the design system on one page, for the owner to review
/// (PLAN step 0.3): colours with their contrast, the type scale, buttons,
/// controls, inputs and cards, in day and night mode.
class DesignShowcaseScreen extends StatefulWidget {
  const DesignShowcaseScreen({super.key});

  @override
  State<DesignShowcaseScreen> createState() => _DesignShowcaseScreenState();
}

class _DesignShowcaseScreenState extends State<DesignShowcaseScreen> {
  Brightness? _mode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final brightness = _mode ?? Theme.of(context).brightness;
    final theme = buildTheme(brightness: brightness);
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.designTitle)),
        body: ListView(
          key: const ValueKey('design-list'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            Text(l10n.designSubtitle, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 12),
            SegmentedButton<Brightness>(
              key: const ValueKey('design-mode'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: Brightness.light, icon: const Icon(Icons.light_mode_outlined), label: Text(l10n.designDay)),
                ButtonSegment(value: Brightness.dark, icon: const Icon(Icons.dark_mode_outlined), label: Text(l10n.designNight)),
              ],
              selected: {brightness},
              onSelectionChanged: (v) => setState(() => _mode = v.first),
            ),
            _Heading(l10n.designColors),
            _Colours(theme: theme),
            _Heading(l10n.designType),
            const _TypeScale(),
            _Heading(l10n.designButtons),
            const _Buttons(),
            _Heading(l10n.designControls),
            const _Controls(),
            _Heading(l10n.designInputs),
            const _Inputs(),
            _Heading(l10n.designCards),
            const _Cards(),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 12),
        child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
      );
}

double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

String _hex(Color c) => '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

/// Each colour with its role and its contrast on the page background.
class _Colours extends StatelessWidget {
  const _Colours({required this.theme});
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = theme.colorScheme;
    final data = theme.extension<DataColors>()!;
    final bg = theme.scaffoldBackgroundColor;
    final rows = [
      (l10n.colorPalm, l10n.colorPalmRole, s.primary, true),
      (l10n.colorSand, l10n.colorSandRole, bg, false),
      (l10n.colorFalaj, l10n.colorFalajRole, s.secondary, true),
      (l10n.colorFalajGraphic, l10n.colorFalajGraphicRole, data.water, false),
      (l10n.colorRed, l10n.colorRedRole, s.error, true),
      (l10n.colorSarooj, l10n.colorSaroojRole, data.heat, true),
      (l10n.colorInk, l10n.colorInkRole, s.onSurface, true),
      (l10n.colorMuted, l10n.colorMutedRole, s.outline, true),
    ];
    return Column(children: [
      for (final (name, role, c, isText) in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(Radii.inner),
                border: Border.all(color: s.outlineVariant),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: theme.textTheme.titleSmall),
                Text(role, style: theme.textTheme.bodySmall?.copyWith(color: s.outline)),
                Text(
                  isText ? '${_hex(c)} · ${l10n.designContrast(_contrast(c, bg).toStringAsFixed(1))}' : _hex(c),
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.labelMedium?.copyWith(color: s.outline),
                ),
              ]),
            ),
          ]),
        ),
    ]);
  }
}

class _TypeScale extends StatelessWidget {
  const _TypeScale();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final styles = [
      ('displaySmall', t.displaySmall!, l10n.designSampleScreenTitle),
      ('headlineSmall', t.headlineSmall!, l10n.designSampleSection),
      ('titleMedium', t.titleMedium!, l10n.designSampleCardTitle),
      ('bodyLarge', t.bodyLarge!, l10n.designSampleBody),
      ('bodyMedium', t.bodyMedium!, l10n.designSampleBody),
      ('labelLarge', t.labelLarge!, l10n.designSampleButton),
      ('bodySmall', t.bodySmall!, l10n.designSampleSecondary),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (name, st, sample) in styles)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$name · ${st.fontSize!.toStringAsFixed(0)} px',
                textDirection: TextDirection.ltr, style: t.labelSmall?.copyWith(color: s.outline)),
            Text(sample, style: st),
          ]),
        ),
    ]);
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void show() => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.designSaved)));
    return Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
      FilledButton.icon(onPressed: show, icon: const Icon(Icons.water_drop_outlined), label: Text(l10n.designDoneWatering)),
      FilledButton.tonal(onPressed: show, child: Text(l10n.designSecondaryAction)),
      OutlinedButton(onPressed: show, child: Text(l10n.designHowCalculated)),
      TextButton(onPressed: show, child: Text(l10n.designCancel)),
      IconButton.filledTonal(onPressed: show, tooltip: l10n.designSecondaryAction, icon: const Icon(Icons.photo_camera_outlined)),
      FilledButton(onPressed: null, child: Text(l10n.designDisabled)),
    ]);
  }
}

class _Controls extends StatefulWidget {
  const _Controls();
  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  int _chip = 0;
  bool _on = true;
  bool _check = false;
  String _seg = 'drip';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chips = [l10n.designChipVegetables, l10n.designChipFruit, l10n.designChipForage];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < chips.length; i++)
          ChoiceChip(label: Text(chips[i]), selected: _chip == i, onSelected: (_) => setState(() => _chip = i)),
      ]),
      const SizedBox(height: 12),
      SegmentedButton<String>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: 'drip', label: Text(l10n.designDrip)),
          ButtonSegment(value: 'flood', label: Text(l10n.designFlood)),
        ],
        selected: {_seg},
        onSelectionChanged: (v) => setState(() => _seg = v.first),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.designQuietHours),
        value: _on,
        onChanged: (v) => setState(() => _on = v),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(l10n.designDontKnow),
        value: _check,
        onChanged: (v) => setState(() => _check = v ?? false),
      ),
    ]);
  }
}

class _Inputs extends StatelessWidget {
  const _Inputs();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(children: [
      TextField(decoration: InputDecoration(labelText: l10n.designAreaLabel, hintText: l10n.designAreaHint)),
      const SizedBox(height: 12),
      TextField(
        decoration: InputDecoration(labelText: l10n.designAreaLabel, errorText: l10n.designAreaError),
      ),
    ]);
  }
}

class _Cards extends StatelessWidget {
  const _Cards();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final data = theme.extension<DataColors>()!;
    Widget tinted(IconData icon, Color fg, Color iconColor, Color bg, String title, String body) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Radii.tile)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(color: fg)),
                const SizedBox(height: 2),
                Text(body, style: theme.textTheme.bodyMedium),
              ]),
            ),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: sectionDecoration(context),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l10n.designSampleCardTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.designSampleBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(l10n.designSampleSecondary, style: theme.textTheme.bodySmall?.copyWith(color: s.outline)),
        ]),
      ),
      tinted(Icons.water_drop_outlined, s.secondary, data.water, data.waterSoft, l10n.designWaterTitle, l10n.designWaterBody),
      tinted(Icons.warning_amber_rounded, s.error, s.error, s.errorContainer, l10n.designWarnTitle, l10n.designWarnBody),
      tinted(Icons.thermostat_outlined, data.heat, data.heat, data.heatSoft, l10n.designHeatTitle, l10n.designHeatBody),
    ]);
  }
}
