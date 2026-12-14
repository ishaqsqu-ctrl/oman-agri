import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/features/advisor/advisor_chat.dart';
import 'package:oman_agri/features/consult/consult_screens.dart' show SignedInGate;
import 'package:oman_agri/l10n/app_localizations.dart';

String failureText(AppLocalizations l, AdvisorFailure f) => switch (f) {
  AdvisorFailure.notConfigured => l.advFailNotConfigured,
  AdvisorFailure.signIn => l.advFailSignIn,
  AdvisorFailure.dailyLimit => l.advFailDailyLimit,
  AdvisorFailure.busy => l.advFailBusy,
  AdvisorFailure.tooLong => l.advFailTooLong,
  AdvisorFailure.network => l.advFailNetwork,
};

String noticeText(AppLocalizations l, AdvisorNotice n) => switch (n) {
  AdvisorNotice.refused => l.advNoticeRefused,
  AdvisorNotice.unfinished => l.advNoticeUnfinished,
  AdvisorNotice.cutShort => l.advNoticeCutShort,
};

/// The model writes light Markdown; the chat shows plain text.
String plainText(String s) => s
    .replaceAll('**', '')
    .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
    .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ');

/// The smart advisor's chat (PLAN 3.3).
class AdvisorChatScreen extends ConsumerStatefulWidget {
  const AdvisorChatScreen({super.key});

  @override
  ConsumerState<AdvisorChatScreen> createState() => _AdvisorChatScreenState();
}

class _AdvisorChatScreenState extends ConsumerState<AdvisorChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    _input.clear();
    final locale = Localizations.localeOf(context).languageCode;
    ref.read(advisorChatProvider.notifier).ask(text, locale: locale);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chat = ref.watch(advisorChatProvider);
    ref.listen(advisorChatProvider.select((s) => s.items.length), (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.advChatTitle),
        actions: [
          IconButton(
            key: const ValueKey('adv-new'),
            tooltip: l10n.advChatNew,
            onPressed: chat.busy || chat.items.isEmpty ? null : () => ref.read(advisorChatProvider.notifier).reset(),
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: SignedInGate(
        message: l10n.advNeedAccount,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    l10n.advChatDisclaimer,
                    key: const ValueKey('adv-disclaimer'),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  if (chat.items.isEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (i, q) in [l10n.advChatEx1, l10n.advChatEx2, l10n.advChatEx3].indexed)
                          ActionChip(key: ValueKey('adv-ex-$i'), label: Text(q), onPressed: () => _send(q)),
                      ],
                    ),
                  for (final item in chat.items) _item(context, item),
                  if (chat.busy)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        key: const ValueKey('adv-thinking'),
                        children: [
                          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 12),
                          Expanded(child: Text(l10n.advChatThinking)),
                        ],
                      ),
                    ),
                  if (chat.full)
                    Text(
                      l10n.advChatFull,
                      key: const ValueKey('adv-full'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('adv-input'),
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        enabled: !chat.full,
                        textInputAction: TextInputAction.send,
                        onSubmitted: chat.busy ? null : _send,
                        decoration: InputDecoration(hintText: l10n.advChatHint, counterText: ''),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      key: const ValueKey('adv-send'),
                      tooltip: l10n.advChatSend,
                      onPressed: chat.busy || chat.full ? null : () => _send(_input.text),
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, ChatItem item) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget bubble(String text, {required bool mine}) => Align(
      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 560),
        decoration: BoxDecoration(
          color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: SelectableText(text, style: theme.textTheme.bodyLarge),
      ),
    );
    return switch (item) {
      UserText(:final text) => bubble(text, mine: true),
      AdvisorText(:final text) => bubble(plainText(text), mine: false),
      ReferralOffer(:final topic, :final summary) => Card(
        key: const ValueKey('adv-refer'),
        color: scheme.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.advChatReferTitle,
                style: theme.textTheme.titleMedium?.copyWith(color: scheme.onTertiaryContainer),
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(summary, style: TextStyle(color: scheme.onTertiaryContainer)),
              ],
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('adv-refer-go'),
                onPressed: () => context.push(
                  Uri(
                    path: '/consult/new',
                    queryParameters: {'topic': topic.name, if (summary.isNotEmpty) 'q': summary},
                  ).toString(),
                ),
                icon: const Icon(Icons.support_agent_outlined),
                label: Text(l10n.advChatReferButton),
              ),
            ],
          ),
        ),
      ),
      NoticeItem(:final notice) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          noticeText(l10n, notice),
          key: ValueKey('adv-notice-${notice.name}'),
          style: theme.textTheme.bodyMedium,
        ),
      ),
      FailureItem(:final failure) => Card(
        key: ValueKey('adv-fail-${failure.name}'),
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(failureText(l10n, failure), style: TextStyle(color: scheme.onErrorContainer)),
        ),
      ),
    };
  }
}
