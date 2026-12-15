import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/features/consult/consult_repository.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/farm_location.dart' show nearestWilayat;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/map/map_labels.dart' show PlaceName, placeNamesProvider;
import 'package:oman_agri/l10n/app_localizations.dart';

/// Picks one photo (camera or gallery), already reduced for upload.
typedef PhotoPicker = Future<ConsultPhoto?> Function(bool camera);

final engineerApplicationsProvider = FutureProvider<List<EngineerProfile>>((ref) async {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).engineerApplications();
});

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => (camera) async {
    final x = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (x == null) return null;
    final name = x.name.toLowerCase();
    final mime =
        x.mimeType ??
        (name.endsWith('.png')
            ? 'image/png'
            : name.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg');
    return ConsultPhoto(await x.readAsBytes(), mime: mime);
  },
);

String topicLabel(AppLocalizations l, ConsultTopic t) => switch (t) {
  ConsultTopic.diagnosis => l.csTopicDiagnosis,
  ConsultTopic.irrigation => l.csTopicIrrigation,
  ConsultTopic.fertilizer => l.csTopicFertilizer,
  ConsultTopic.spray => l.csTopicSpray,
  ConsultTopic.other => l.csTopicOther,
};

String statusLabel(AppLocalizations l, ConsultStatus s) => switch (s) {
  ConsultStatus.open => l.csStatusOpen,
  ConsultStatus.claimed => l.csStatusClaimed,
  ConsultStatus.answered => l.csStatusAnswered,
  ConsultStatus.closed => l.csStatusClosed,
};

String outcomeLabel(AppLocalizations l, DiagnosisOutcome o) => switch (o) {
  DiagnosisOutcome.confirmedPest => l.csOutcomeConfirmedPest,
  DiagnosisOutcome.unlistedPest => l.csOutcomeUnlistedPest,
  DiagnosisOutcome.nutrient => l.csOutcomeNutrient,
  DiagnosisOutcome.waterSalinity => l.csOutcomeWater,
  DiagnosisOutcome.otherCause => l.csOutcomeOther,
  DiagnosisOutcome.unsure => l.csOutcomeUnsure,
};

/// Consultations need an account: the engineer must know whom to answer.
class SignedInGate extends ConsumerWidget {
  const SignedInGate({super.key, required this.child, this.message});
  final Widget child;

  /// Why an account is needed; defaults to the consultation wording.
  final String? message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final signedIn = ref.watch(hasBackendProvider) && ref.watch(accountProvider).asData?.value != null;
    if (signedIn) return child;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              message ?? l10n.csNeedAccount,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('cs-signin'),
              onPressed: () => context.push('/account'),
              child: Text(l10n.accountEntry),
            ),
          ],
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status(this.status);
  final ConsultStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      ConsultStatus.open => scheme.tertiary,
      ConsultStatus.claimed => scheme.secondary,
      ConsultStatus.answered => scheme.primary,
      ConsultStatus.closed => scheme.outline,
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color),
      label: Text(statusLabel(l10n, status), style: TextStyle(color: color)),
    );
  }
}

class _CaseTile extends ConsumerWidget {
  const _CaseTile(this.c);
  final Consultation c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final crop = snap?.crops.where((x) => x.id == c.cropId).firstOrNull;
    final when = DateFormat.yMMMd(loc.toLanguageTag()).format(c.createdAt.toLocal());
    final notes = ref.watch(unreadNotesProvider).asData?.value ?? const [];
    final isNew = notes.any((n) => n.consultationId == c.id);
    final icon = Icon(c.topic == ConsultTopic.diagnosis ? Icons.bug_report_outlined : Icons.forum_outlined);
    return Card(
      child: ListTile(
        key: ValueKey('cs-case-${c.id}'),
        leading: isNew ? Badge(key: ValueKey('cs-new-${c.id}'), label: Text(l10n.csNew), child: icon) : icon,
        title: Text(c.question, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text([topicLabel(l10n, c.topic), ?crop?.localizedName(loc), when].join(' · ')),
        trailing: _Status(c.status),
        onTap: () => context.push('/consult/${c.id}'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Farmer: ask

class AskEngineerScreen extends ConsumerStatefulWidget {
  const AskEngineerScreen({super.key, this.topic, this.cropId, this.pestId, this.farmId, this.question});
  final ConsultTopic? topic;
  final String? cropId, pestId, farmId;

  /// Pre-filled question, e.g. the advisor's summary; the farmer can edit it.
  final String? question;

  @override
  ConsumerState<AskEngineerScreen> createState() => _AskEngineerScreenState();
}

class _AskEngineerScreenState extends ConsumerState<AskEngineerScreen> {
  late ConsultTopic _topic = widget.topic ?? ConsultTopic.diagnosis;
  late String? _farmId = widget.farmId;
  late final _question = TextEditingController(text: widget.question);
  final _photos = <ConsultPhoto>[];
  bool _consent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _add(bool camera) async {
    final p = await ref.read(photoPickerProvider)(camera);
    if (p != null && mounted) setState(() => _photos.add(p));
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_question.text.trim().length < 3) {
      setState(() => _error = l10n.csQuestionTooShort);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final snap = ref.read(knowledgeProvider).asData?.value;
    final farm = ref.read(farmRecordsProvider).where((f) => f.id == _farmId).firstOrNull;
    final cropId = farm?.cropId ?? widget.cropId;
    var places = const <PlaceName>[];
    try {
      places = await ref.read(placeNamesProvider.future);
    } catch (_) {}
    final wilayatId = farm == null ? null : nearestWilayat(places, farm.location.lat, farm.location.lon)?.id;
    final suspected = widget.pestId == null ? null : snap?.pests[widget.pestId];
    final route = consultRoute(_topic, suspected);
    try {
      final c = await ref
          .read(consultRepositoryProvider)
          .open(
            NewConsultation(
              topic: _topic,
              question: _question.text,
              cropId: cropId,
              wilayatId: wilayatId,
              farmContext: farm == null ? const {} : farmContextOf(farm),
              photos: List.of(_photos),
              suspectedPestId: widget.pestId,
              aiRoute: route.route,
              aiReasons: route.reasons,
              trainingConsent: _consent && _photos.isNotEmpty,
            ),
          );
      ref.read(consultRefreshProvider.notifier).bump();
      if (mounted) context.pushReplacement('/consult/${c.id}');
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = l10n.csSendFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final farms = ref.watch(farmRecordsProvider);
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final pest = widget.pestId == null ? null : snap?.pests[widget.pestId];
    final ministry = _topic == ConsultTopic.diagnosis && pest?.referral == PestReferral.ministry;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.csAskTitle)),
      body: SignedInGate(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.csAskIntro, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 16),
            Text(l10n.csTopic, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in ConsultTopic.values)
                  ChoiceChip(
                    key: ValueKey('cs-topic-${t.name}'),
                    label: Text(topicLabel(l10n, t)),
                    selected: _topic == t,
                    onSelected: (_) => setState(() => _topic = t),
                  ),
              ],
            ),
            if (pest != null) ...[const SizedBox(height: 12), Text(l10n.csSuspected(pest.name(loc)))],
            if (ministry) ...[
              const SizedBox(height: 12),
              Card(
                key: const ValueKey('cs-ministry'),
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    l10n.csMinistryNote,
                    style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (farms.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                key: const ValueKey('cs-farm'),
                initialValue: _farmId,
                decoration: InputDecoration(labelText: l10n.csFarm, helperText: l10n.csFarmHelp),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.csNoFarm)),
                  for (final f in farms) DropdownMenuItem(value: f.id, child: Text(f.name)),
                ],
                onChanged: (v) => setState(() => _farmId = v),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              key: const ValueKey('cs-question'),
              controller: _question,
              minLines: 4,
              maxLines: 8,
              maxLength: 2000,
              decoration: InputDecoration(labelText: l10n.csQuestion, hintText: l10n.csQuestionHint),
            ),
            const SizedBox(height: 8),
            Text(l10n.csPhotos, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(l10n.csPhotosHint),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _photos[i].bytes,
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 96,
                            height: 96,
                            color: Colors.black12,
                            child: const Icon(Icons.image_outlined),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: 0,
                        end: 0,
                        child: IconButton.filledTonal(
                          key: ValueKey('cs-photo-remove-$i'),
                          tooltip: l10n.csRemovePhoto,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _photos.removeAt(i)),
                        ),
                      ),
                    ],
                  ),
                if (_photos.length < 3) ...[
                  OutlinedButton.icon(
                    key: const ValueKey('cs-camera'),
                    onPressed: _busy ? null : () => _add(true),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(l10n.csCamera),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('cs-gallery'),
                    onPressed: _busy ? null : () => _add(false),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.csGallery),
                  ),
                ],
              ],
            ),
            if (_photos.isNotEmpty)
              CheckboxListTile(
                key: const ValueKey('cs-consent'),
                contentPadding: EdgeInsets.zero,
                value: _consent,
                onChanged: (v) => setState(() => _consent = v ?? false),
                title: Text(l10n.csConsent),
                subtitle: Text(l10n.csConsentHelp),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                key: const ValueKey('cs-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('cs-submit'),
              onPressed: _busy ? null : _submit,
              icon: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_outlined),
              label: Text(l10n.csSubmit),
            ),
            const SizedBox(height: 8),
            Text(l10n.csEmergency, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Farmer: my cases

class MyConsultationsScreen extends ConsumerWidget {
  const MyConsultationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.csMineTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('cs-new'),
        onPressed: () => context.push('/consult/new'),
        icon: const Icon(Icons.add_comment_outlined),
        label: Text(l10n.csAskTitle),
      ),
      body: SignedInGate(
        child: ref
            .watch(myConsultationsProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(child: Text(l10n.csLoadFailed)),
              data: (list) => list.isEmpty
                  ? Center(
                      child: Padding(padding: const EdgeInsets.all(24), child: Text(l10n.csMineEmpty)),
                    )
                  : RefreshIndicator(
                      onRefresh: () async => ref.read(consultRefreshProvider.notifier).bump(),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        children: [for (final c in list) _CaseTile(c)],
                      ),
                    ),
            ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// One case: both the farmer and the engineer use this screen.

class ConsultThreadScreen extends ConsumerStatefulWidget {
  const ConsultThreadScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ConsultThreadScreen> createState() => _ConsultThreadScreenState();
}

class _ConsultThreadScreenState extends ConsumerState<ConsultThreadScreen> {
  final _reply = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _markRead());
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  /// Opening the case reads its notifications; a reply that arrives while it
  /// is open is read too, and the thread reloads to show it.
  Future<void> _markRead() async {
    if (!mounted) return;
    try {
      await ref.read(consultRepositoryProvider).markRead(widget.id);
    } catch (_) {
      return;
    }
    if (mounted) ref.read(consultRefreshProvider.notifier).bump();
  }

  Future<void> _run(Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action();
      ref.read(consultRefreshProvider.notifier).bump();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.csSendFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _close() async {
    final l10n = AppLocalizations.of(context);
    final rating = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.csRateTitle),
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  key: ValueKey('cs-rate-$i'),
                  tooltip: '$i',
                  icon: const Icon(Icons.star_outline),
                  onPressed: () => Navigator.pop(ctx, i),
                ),
            ],
          ),
          TextButton(
            key: const ValueKey('cs-rate-skip'),
            onPressed: () => Navigator.pop(ctx, 0),
            child: Text(l10n.csRateSkip),
          ),
        ],
      ),
    );
    if (rating == null) return;
    await _run(() => ref.read(consultRepositoryProvider).close(widget.id, rating: rating == 0 ? null : rating));
  }

  Future<void> _confirm(Consultation c) async {
    final snap = ref.read(knowledgeProvider).asData?.value;
    final result = await showDialog<_Confirmation>(
      context: context,
      builder: (_) => _ConfirmDialog(consultation: c, snapshot: snap),
    );
    if (result == null) return;
    await _run(
      () => ref
          .read(consultRepositoryProvider)
          .confirm(
            c.id,
            result.outcome,
            pestId: result.pestId,
            otherName: result.otherName,
            ministryReported: result.ministry,
            note: result.note,
          ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).csConfirmed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(unreadNotesProvider, (prev, next) {
      bool has(AsyncValue<List<UnreadNote>>? v) => v?.asData?.value.any((n) => n.consultationId == widget.id) ?? false;
      if (has(next) && !has(prev)) _markRead();
    });
    final l10n = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final repo = ref.watch(consultRepositoryProvider);
    final me = repo.userId;
    final caseAsync = ref.watch(consultationProvider(widget.id));
    final snap = ref.watch(knowledgeProvider).asData?.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.csCaseTitle)),
      body: SignedInGate(
        child: caseAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(child: Text(l10n.csLoadFailed)),
          data: (c) {
            if (c == null) return Center(child: Text(l10n.csLoadFailed));
            final isFarmer = c.farmerId == me;
            final isMyEngineer = c.engineerId != null && c.engineerId == me;
            final canWrite =
                (isFarmer || isMyEngineer) && (c.status == ConsultStatus.claimed || c.status == ConsultStatus.answered);
            final crop = snap?.crops.where((x) => x.id == c.cropId).firstOrNull;
            final pest = c.suspectedPestId == null ? null : snap?.pests[c.suspectedPestId];
            final messages = ref.watch(consultMessagesProvider(widget.id)).asData?.value ?? const [];
            return Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async => ref.read(consultRefreshProvider.notifier).bump(),
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                [topicLabel(l10n, c.topic), ?crop?.localizedName(loc)].join(' · '),
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            _Status(c.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          c.question,
                          key: const ValueKey('cs-question-text'),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        if (pest != null) ...[const SizedBox(height: 8), Text(l10n.csSuspected(pest.name(loc)))],
                        if (c.isMinistry) ...[
                          const SizedBox(height: 8),
                          Card(
                            key: const ValueKey('cs-ministry'),
                            color: Theme.of(context).colorScheme.errorContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                isFarmer ? l10n.csMinistryNote : l10n.csMinistryEngineer,
                                style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                              ),
                            ),
                          ),
                        ],
                        if (c.photoPaths.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [for (final p in c.photoPaths) _RemotePhoto(path: p)],
                          ),
                        ],
                        if (!isFarmer && c.farmContext.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _FarmContextCard(c.farmContext),
                        ],
                        const Divider(height: 32),
                        if (messages.isEmpty)
                          Text(
                            c.status == ConsultStatus.open ? l10n.csWaiting : l10n.csNoMessages,
                            key: const ValueKey('cs-waiting'),
                          ),
                        for (final m in messages) _Bubble(message: m, mine: m.authorId == me),
                      ],
                    ),
                  ),
                ),
                _actions(c, isFarmer: isFarmer, isMyEngineer: isMyEngineer),
                if (canWrite)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('cs-reply'),
                              controller: _reply,
                              minLines: 1,
                              maxLines: 4,
                              maxLength: 4000,
                              decoration: InputDecoration(hintText: l10n.csReplyHint, counterText: ''),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            key: const ValueKey('cs-send'),
                            tooltip: l10n.csSend,
                            onPressed: _busy
                                ? null
                                : () {
                                    final t = _reply.text.trim();
                                    if (t.isEmpty) return;
                                    _reply.clear();
                                    _run(() => repo.send(c.id, t));
                                  },
                            icon: const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _actions(Consultation c, {required bool isFarmer, required bool isMyEngineer}) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(consultRepositoryProvider);
    final isEngineer = ref.watch(isEngineerProvider).asData?.value ?? false;
    final buttons = <Widget>[
      if (isEngineer && c.status == ConsultStatus.open && !isFarmer)
        FilledButton(
          key: const ValueKey('cs-claim'),
          onPressed: _busy ? null : () => _run(() => repo.claim(c.id)),
          child: Text(l10n.csClaim),
        ),
      if (isMyEngineer && c.status == ConsultStatus.claimed && c.answeredAt == null)
        OutlinedButton(
          key: const ValueKey('cs-release'),
          onPressed: _busy ? null : () => _run(() => repo.release(c.id)),
          child: Text(l10n.csRelease),
        ),
      if (isMyEngineer && c.topic == ConsultTopic.diagnosis && c.status != ConsultStatus.closed)
        FilledButton.tonal(
          key: const ValueKey('cs-confirm'),
          onPressed: _busy ? null : () => _confirm(c),
          child: Text(l10n.csConfirm),
        ),
      if (isFarmer && c.status != ConsultStatus.closed)
        OutlinedButton(key: const ValueKey('cs-close'), onPressed: _busy ? null : _close, child: Text(l10n.csClose)),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(spacing: 8, runSpacing: 8, children: buttons),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});
  final ConsultMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final time = DateFormat.Md().add_Hm().format(message.createdAt.toLocal());
    return Align(
      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.body, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 4),
            Text(time, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _RemotePhoto extends ConsumerWidget {
  const _RemotePhoto({required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String?>(
      future: ref.read(consultRepositoryProvider).photoUrl(path),
      builder: (context, snap) {
        final url = snap.data;
        const box = SizedBox(width: 120, height: 120, child: Icon(Icons.image_outlined));
        if (url == null) return Container(color: Colors.black12, child: box);
        return InkWell(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(url))),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              width: 120,
              height: 120,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: Colors.black12, child: box),
            ),
          ),
        );
      },
    );
  }
}

class _FarmContextCard extends StatelessWidget {
  const _FarmContextCard(this.ctx);
  final Map<String, Object?> ctx;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? v(String k) => ctx[k]?.toString();
    final rows = <(String, String?)>[
      (l10n.csCtxArea, ctx['area_m2'] == null ? null : '${v('area_m2')} m²'),
      (l10n.csCtxPlanted, v('planted_on')),
      (l10n.csCtxIrrigation, v('irrigation')),
      (
        l10n.csCtxWater,
        [v('water_source'), if (ctx['water_ec_dsm'] != null) '${v('water_ec_dsm')} dS/m'].nonNulls.join(' · '),
      ),
      (
        l10n.csCtxSoil,
        [
          v('soil_texture') ?? v('soil_hand'),
          if (ctx['soil_ec_dsm'] != null) 'EC ${v('soil_ec_dsm')}',
          if (ctx['soil_ph'] != null) 'pH ${v('soil_ph')}',
        ].nonNulls.join(' · '),
      ),
      (l10n.csCtxTrees, v('trees')),
      (l10n.csCtxLocation, ctx['lat'] == null ? null : '${v('lat')}, ${v('lon')}'),
    ];
    return Card(
      key: const ValueKey('cs-farm-context'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.csFarmContext, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            for (final (k, val) in rows)
              if (val != null && val.isNotEmpty) Text('$k: $val'),
          ],
        ),
      ),
    );
  }
}

class _Confirmation {
  const _Confirmation(this.outcome, {this.pestId, this.otherName, this.ministry = false, this.note});
  final DiagnosisOutcome outcome;
  final String? pestId, otherName, note;
  final bool ministry;
}

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({required this.consultation, required this.snapshot});
  final Consultation consultation;
  final KnowledgeSnapshot? snapshot;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  DiagnosisOutcome _outcome = DiagnosisOutcome.confirmedPest;
  late String? _pest = widget.consultation.suspectedPestId;
  bool _ministry = false;
  final _other = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final snap = widget.snapshot;
    final crop = snap?.crops.where((c) => c.id == widget.consultation.cropId).firstOrNull;
    // The crop's closed library first; the whole library when the crop is unknown.
    final ids = crop != null && crop.pests.isNotEmpty ? [for (final l in crop.pests) l.pestId] : [...?snap?.pests.keys];
    final pests = [for (final id in ids) ?snap?.pests[id]];
    final valid = _outcome != DiagnosisOutcome.confirmedPest || _pest != null;
    return AlertDialog(
      title: Text(l10n.csConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<DiagnosisOutcome>(
              key: const ValueKey('cs-outcome'),
              initialValue: _outcome,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.csOutcome),
              items: [
                for (final o in DiagnosisOutcome.values) DropdownMenuItem(value: o, child: Text(outcomeLabel(l10n, o))),
              ],
              onChanged: (v) => setState(() => _outcome = v ?? _outcome),
            ),
            if (_outcome == DiagnosisOutcome.confirmedPest)
              DropdownButtonFormField<String>(
                key: const ValueKey('cs-pest'),
                initialValue: ids.contains(_pest) ? _pest : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.csPest),
                items: [for (final p in pests) DropdownMenuItem(value: p.id, child: Text(p.name(loc)))],
                onChanged: (v) => setState(() {
                  _pest = v;
                  _ministry = snap?.pests[v]?.referral == PestReferral.ministry || _ministry;
                }),
              )
            else if (_outcome != DiagnosisOutcome.unsure)
              TextField(
                key: const ValueKey('cs-other'),
                controller: _other,
                decoration: InputDecoration(labelText: l10n.csOtherName),
              ),
            SwitchListTile(
              key: const ValueKey('cs-ministry-reported'),
              contentPadding: EdgeInsets.zero,
              value: _ministry,
              onChanged: (v) => setState(() => _ministry = v),
              title: Text(l10n.csMinistryReported),
            ),
            TextField(
              key: const ValueKey('cs-note'),
              controller: _note,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.csNote),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: const ValueKey('cs-confirm-save'),
          onPressed: !valid
              ? null
              : () => Navigator.pop(
                  context,
                  _Confirmation(
                    _outcome,
                    pestId: _outcome == DiagnosisOutcome.confirmedPest ? _pest : null,
                    otherName: _other.text.trim().isEmpty ? null : _other.text.trim(),
                    ministry: _ministry,
                    note: _note.text.trim().isEmpty ? null : _note.text.trim(),
                  ),
                ),
          child: Text(l10n.csSave),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Engineer dashboard

class EngineerDashboardScreen extends ConsumerWidget {
  const EngineerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SignedInGate(
      child: ref
          .watch(isEngineerProvider)
          .when(
            loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
            error: (_, _) => Scaffold(
              appBar: AppBar(title: Text(l10n.csEngineerTitle)),
              body: Center(child: Text(l10n.csLoadFailed)),
            ),
            data: (yes) => yes ? const _EngineerTabs() : const _EngineerApply(),
          ),
    );
  }
}

class _EngineerTabs extends ConsumerWidget {
  const _EngineerTabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    Widget list(AsyncValue<List<Consultation>> v, String empty) => v.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: Text(l10n.csLoadFailed)),
      data: (items) => RefreshIndicator(
        onRefresh: () async => ref.read(consultRefreshProvider.notifier).bump(),
        child: items.isEmpty
            ? ListView(
                children: [Padding(padding: const EdgeInsets.all(24), child: Text(empty))],
              )
            : ListView(padding: const EdgeInsets.all(16), children: [for (final c in items) _CaseTile(c)]),
      ),
    );
    final queue = ref.watch(engineerQueueProvider);
    final mine = ref.watch(engineerAssignedProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.csEngineerTitle),
          bottom: TabBar(
            tabs: [
              Tab(key: const ValueKey('eng-tab-queue'), text: l10n.csQueue(queue.asData?.value.length ?? 0)),
              Tab(key: const ValueKey('eng-tab-mine'), text: l10n.csAssigned(mine.asData?.value.length ?? 0)),
            ],
          ),
        ),
        body: TabBarView(children: [list(queue, l10n.csQueueEmpty), list(mine, l10n.csAssignedEmpty)]),
      ),
    );
  }
}

class _EngineerApply extends ConsumerStatefulWidget {
  const _EngineerApply();

  @override
  ConsumerState<_EngineerApply> createState() => _EngineerApplyState();
}

class _EngineerApplyState extends ConsumerState<_EngineerApply> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _spec = <String>{};
  bool _busy = false;

  static const specialties = [
    'plant_protection',
    'irrigation',
    'soil_fertility',
    'date_palm',
    'vegetables',
    'fruit_trees',
  ];

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(myEngineerProfileProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.csEngineerTitle)),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.csLoadFailed)),
        data: (p) => p != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.csPending(p.fullName),
                    key: const ValueKey('eng-pending'),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(l10n.csApplyIntro, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('eng-name'),
                    controller: _name,
                    decoration: InputDecoration(labelText: l10n.csFullName),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in specialties)
                        FilterChip(
                          key: ValueKey('eng-spec-$s'),
                          label: Text(specialtyLabel(l10n, s)),
                          selected: _spec.contains(s),
                          onSelected: (v) => setState(() => v ? _spec.add(s) : _spec.remove(s)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('eng-bio'),
                    controller: _bio,
                    maxLines: 4,
                    maxLength: 1000,
                    decoration: InputDecoration(labelText: l10n.csBio),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const ValueKey('eng-apply'),
                    onPressed: _busy || _name.text.trim().length < 2
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            try {
                              await ref
                                  .read(consultRepositoryProvider)
                                  .applyAsEngineer(
                                    EngineerProfile(
                                      id: '',
                                      fullName: _name.text,
                                      specialties: _spec.toList(),
                                      bio: _bio.text.trim().isEmpty ? null : _bio.text.trim(),
                                    ),
                                  );
                              ref.read(consultRefreshProvider.notifier).bump();
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.csSendFailed)));
                              }
                            } finally {
                              if (mounted) setState(() => _busy = false);
                            }
                          },
                    child: Text(l10n.csApply),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The admin's list of engineer applications (verify / revoke).
class EngineerApplicationsCard extends ConsumerWidget {
  const EngineerApplicationsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(engineerApplicationsProvider)
        .when(
          loading: () => const SizedBox.shrink(),
          // Not reachable (offline, or tests without a server): the rest of the panel still works.
          error: (_, _) => const SizedBox.shrink(),
          data: (list) {
            return Card(
              key: const ValueKey('admin-engineers'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.csAdminEngineers, style: Theme.of(context).textTheme.titleMedium),
                    if (list.isEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l10n.csAdminNone)),
                    for (final e in list)
                      SwitchListTile(
                        key: ValueKey('admin-eng-${e.id}'),
                        contentPadding: EdgeInsets.zero,
                        value: e.verified,
                        title: Text(e.fullName),
                        subtitle: Text(e.specialties.map((s) => specialtyLabel(l10n, s)).join(l10n.listSeparator)),
                        onChanged: (v) async {
                          await ref.read(consultRepositoryProvider).verifyEngineer(e.id, v);
                          ref.read(consultRefreshProvider.notifier).bump();
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
  }
}

String specialtyLabel(AppLocalizations l, String s) => switch (s) {
  'plant_protection' => l.csSpecProtection,
  'irrigation' => l.csSpecIrrigation,
  'soil_fertility' => l.csSpecSoil,
  'date_palm' => l.csSpecPalm,
  'vegetables' => l.csSpecVegetables,
  'fruit_trees' => l.csSpecFruit,
  _ => s,
};
