import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/calendar/durur_ui.dart';
import 'package:oman_agri/features/calendar/farm_events.dart';
import 'package:oman_agri/features/calendar/omani_hijri.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/crop_art.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/farm_store.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

DateTime _day(DateTime x) => DateTime(x.year, x.month, x.day);

/// Umm al-Qura date: day, month name (in [lang]) and year.
/// Omani Hijri date (official announcements, else Umm al-Qura) with month name.
({int day, String month, int year, bool official}) hijriOf(
    DateTime date, String lang, List<HijriStart> starts) {
  final h = omaniHijri(date, starts);
  return (day: h.day, month: hijriMonthName(h.month, lang), year: h.year, official: h.official);
}

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final today = _day(ref.read(todayProvider));
    _month = DateTime(today.year, today.month);
    _selected = today;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final today = _day(ref.watch(todayProvider));
    final crops = {
      for (final c in ref.watch(knowledgeProvider).asData?.value.crops ?? const <Crop>[]) c.id: c
    };
    final plantings = ref.watch(farmProvider);
    final starts = ref.watch(hijriStartsProvider).asData?.value ?? const <HijriStart>[];
    final events = farmEvents(plantings, crops);
    final byDay = <DateTime, List<FarmEvent>>{};
    for (final e in events) {
      byDay.putIfAbsent(e.date, () => []).add(e);
    }
    final next = upcoming(events, today).take(6).toList();
    final selectedEvents = byDay[_selected] ?? const <FarmEvent>[];

    return TabPage(
      header: TerraceHeader(title: l10n.calendarTitle, subtitle: l10n.calendarSubtitle, seed: 2),
      children: [
        _TodayCard(today: today, lang: lang, starts: starts),
        const SizedBox(height: 16),
        DarrCard(date: _selected),
        const SizedBox(height: 16),
        _MonthGrid(
          month: _month,
          today: today,
          selected: _selected,
          marked: byDay.keys.toSet(),
          lang: lang,
          starts: starts,
          onMonth: (m) => setState(() => _month = m),
          onSelect: (d) => setState(() => _selected = d),
          onToday: () => setState(() {
            _month = DateTime(today.year, today.month);
            _selected = today;
          }),
        ),
        const SizedBox(height: 16),
        _Card(
          title: l10n.calendarDayEvents,
          subtitle: latinDigits(DateFormat.MMMMEEEEd(lang).format(_selected)),
          child: selectedEvents.isEmpty
              ? Text(l10n.calendarNoEventsDay,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline))
              : Column(children: [for (final e in selectedEvents) _EventRow(event: e, today: today)]),
        ),
        const SizedBox(height: 16),
        _Card(
          title: l10n.calendarUpcoming,
          child: plantings.isEmpty
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l10n.calendarEmptyFarm, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  FilledButton.tonal(onPressed: () => context.go('/farm'), child: Text(l10n.calendarGoToFarm)),
                ])
              : next.isEmpty
                  ? Text(l10n.calendarNoEventsDay,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline))
                  : Column(children: [
                      for (var i = 0; i < next.length; i++)
                        _TimelineRow(event: next[i], today: today, first: i == 0, last: i == next.length - 1),
                    ]),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(l10n.calendarPlantNowLater,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.today, required this.lang, required this.starts});
  final List<HijriStart> starts;
  final DateTime today;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final h = hijriOf(today, lang, starts);
    final hDay = omaniHijri(today, starts).day;
    final muted = theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.outline);
    Widget side(String label, String day, String rest, {Widget? art}) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: muted),
            const SizedBox(height: 2),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text(day,
                  style: theme.textTheme.displayMedium?.copyWith(color: theme.colorScheme.primary, height: 1.05)),
              if (art != null) ...[const SizedBox(width: 10), art],
            ]),
            Text(rest, style: theme.textTheme.titleSmall),
          ]),
        );
    return Container(
      key: const ValueKey('calendar-today'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: sectionDecoration(context, color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(latinDigits(DateFormat.EEEE(lang).format(today)), style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            side(l10n.calendarGregorian, '${today.day}',
                latinDigits('${DateFormat.MMMM(lang).format(today)} ${today.year}')),
            VerticalDivider(width: 24, color: theme.colorScheme.outlineVariant),
            side(
              l10n.calendarHijri,
              '$hDay',
              '${h.month} ${h.year} ${l10n.calendarHijriSuffix}',
              art: Semantics(
                label: l10n.calendarMoonAge(hDay),
                child: SizedBox(width: 28, height: 28, child: CustomPaint(painter: _MoonPainter(hDay, dark: theme.brightness == Brightness.dark))),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Text(h.official ? l10n.calendarHijriOfficial : l10n.calendarHijriNote,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.65))),
      ]),
    );
  }
}

/// The moon as it looks on this day of the Hijri month (lunar months begin at
/// the new crescent, so the day is the moon's age).
class _MoonPainter extends CustomPainter {
  _MoonPainter(this.day, {required this.dark});
  final int day;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    final lit = dark ? const Color(0xFFF4F1E4) : const Color(0xFFE2B455);
    final shadow = dark ? const Color(0xFF2B3A34) : const Color(0xFFC9D2C6);
    // Phase 0 new .. 0.5 full .. 1 new. A shadow disc slides off the moon
    // while it waxes (light grows from the right) and back on as it wanes.
    final p = ((day - 1) / 29.5).clamp(0.0, 1.0);
    final dx = p < 0.5 ? -2 * r * (p / 0.5) : 2 * r * (1 - (p - 0.5) / 0.5);
    final disc = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    canvas.save();
    canvas.clipPath(disc);
    canvas.drawCircle(c, r, Paint()..color = lit);
    canvas.drawCircle(c.translate(dx, 0), r * 1.02, Paint()..color = shadow);
    canvas.restore();
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = lit.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(covariant _MoonPainter o) => o.day != day || o.dark != dark;
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.selected,
    required this.marked,
    required this.lang,
    required this.starts,
    required this.onMonth,
    required this.onSelect,
    this.onToday,
  });
  final VoidCallback? onToday;
  final DateTime month, today, selected;
  final Set<DateTime> marked;
  final String lang;
  final List<HijriStart> starts;
  final ValueChanged<DateTime> onMonth, onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ml = MaterialLocalizations.of(context);
    final first = ml.firstDayOfWeekIndex; // 0 = Sunday
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final lead = (DateTime(month.year, month.month).weekday % 7 - first + 7) % 7;
    final hStart = hijriOf(month, lang, starts),
        hEnd = hijriOf(DateTime(month.year, month.month, days), lang, starts);
    final hRange = hStart.month == hEnd.month
        ? '${hStart.month} ${hStart.year}'
        : '${hStart.month} – ${hEnd.month} ${hEnd.year}';
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(children: [
        Row(children: [
          IconButton(
            tooltip: l10n.previousMonth,
            icon: const Icon(Icons.chevron_left),
            onPressed: () => onMonth(DateTime(month.year, month.month - 1)),
          ),
          Expanded(
            child: Column(children: [
              Text(latinDigits(DateFormat.yMMMM(lang).format(month)), style: theme.textTheme.titleMedium),
              Text(hRange, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
              if (onToday != null && (month.year != today.year || month.month != today.month))
                TextButton(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: onToday,
                  child: Text(l10n.calendarJumpToday),
                ),
            ]),
          ),
          IconButton(
            tooltip: l10n.nextMonth,
            icon: const Icon(Icons.chevron_right),
            onPressed: () => onMonth(DateTime(month.year, month.month + 1)),
          ),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Center(
                child: Text(ml.narrowWeekdays[(first + i) % 7],
                    style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.outline)),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.82,
          children: [
            for (var i = 0; i < lead; i++) const SizedBox.shrink(),
            for (var d = 1; d <= days; d++)
              _DayCell(
                date: DateTime(month.year, month.month, d),
                hijriDay: omaniHijri(DateTime(month.year, month.month, d), starts).day,
                isToday: DateUtils.isSameDay(DateTime(month.year, month.month, d), today),
                isSelected: DateUtils.isSameDay(DateTime(month.year, month.month, d), selected),
                marked: marked.contains(DateTime(month.year, month.month, d)),
                onTap: onSelect,
              ),
          ],
        ),
      ]),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.hijriDay,
    required this.isToday,
    required this.isSelected,
    required this.marked,
    required this.onTap,
  });
  final DateTime date;
  final int hijriDay;
  final bool isToday, isSelected, marked;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = isSelected ? scheme.onPrimary : scheme.onSurface;
    final weekend = date.weekday == DateTime.friday || date.weekday == DateTime.saturday;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: isSelected ? scheme.primary : (weekend ? scheme.surfaceContainerLow : Colors.transparent),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isToday && !isSelected ? BorderSide(color: scheme.primary, width: 1.5) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onTap(date),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${date.day}', style: theme.textTheme.titleSmall?.copyWith(color: fg)),
            Text('$hijriDay', style: theme.textTheme.labelSmall?.copyWith(color: fg.withValues(alpha: 0.55))),
            const SizedBox(height: 2),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: marked ? (isSelected ? scheme.onPrimary : DataColors.of(context).heat) : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, this.subtitle, required this.child});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: theme.textTheme.titleLarge),
        if (subtitle != null)
          Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
        const SizedBox(height: 10),
        child,
      ]),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.today, this.showDate = false});
  final FarmEvent event;
  final DateTime today;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final name = event.crop.localizedName(locale);
    final text = switch (event.kind) {
      FarmEventKind.planted => l10n.eventPlanted(name),
      FarmEventKind.stageStarts => l10n.eventStageStarts(name, stageLabel(l10n, event.stage!)),
      FarmEventKind.harvest => l10n.eventHarvest(name),
    };
    final tint = cropTint(event.crop, dark: theme.brightness == Brightness.dark);
    final days = event.date.difference(today).inDays;
    return InkWell(
      onTap: () => context.push('/crops/${event.crop.id}'),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: tint.soft, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: event.kind == FarmEventKind.harvest
                ? const Icon(Icons.agriculture_outlined)
                : CropArt(cropArtAsset(event.crop), size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text, style: theme.textTheme.titleSmall),
              if (showDate)
                Text('${latinDigits(DateFormat.MMMd(locale.languageCode).format(event.date))} · ${l10n.inDays(days)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: tint.deep)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// An upcoming event on a vertical line: the date at the start, the event beside it.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.today, required this.first, required this.last});
  final FarmEvent event;
  final DateTime today;
  final bool first, last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final tint = cropTint(event.crop, dark: theme.brightness == Brightness.dark);
    final line = theme.colorScheme.outlineVariant;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 44,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${event.date.day}', style: theme.textTheme.titleMedium?.copyWith(color: tint.deep, height: 1.1)),
            Text(latinDigits(DateFormat.MMM(lang).format(event.date)),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall),
          ]),
        ),
        SizedBox(
          width: 18,
          child: Column(children: [
            Expanded(child: Container(width: 2, color: first ? Colors.transparent : line)),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: tint.deep, shape: BoxShape.circle),
            ),
            Expanded(child: Container(width: 2, color: last ? Colors.transparent : line)),
          ]),
        ),
        const SizedBox(width: 6),
        Expanded(child: _EventRow(event: event, today: today, showDate: true)),
      ]),
    );
  }
}
