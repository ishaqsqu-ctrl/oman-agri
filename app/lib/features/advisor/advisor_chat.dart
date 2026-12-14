import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/features/advisor/advisor_tools.dart';
import 'package:oman_agri/features/consult/consult_repository.dart' show ConsultTopic;
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_screen.dart' show fertilizerPlanProvider;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The advisor stays hidden until the owner approves its instructions
/// (docs/design_3.3_advisor.md): on in review builds, or with
/// --dart-define=ADVISOR_ENABLED=true.
const advisorEnabled = bool.fromEnvironment('ADVISOR_ENABLED') || showDrafts;
final advisorEnabledProvider = Provider<bool>((ref) => advisorEnabled);

/// One model turn from the server function.
class AdvisorReply {
  const AdvisorReply({required this.content, this.stopReason, this.quotaLeft});
  final List<Map<String, Object?>> content;
  final String? stopReason;
  final int? quotaLeft;
}

enum AdvisorFailure { notConfigured, signIn, dailyLimit, busy, tooLong, network }

class AdvisorException implements Exception {
  const AdvisorException(this.failure);
  final AdvisorFailure failure;
  @override
  String toString() => 'AdvisorException(${failure.name})';
}

abstract class AdvisorBackend {
  Future<AdvisorReply> send(List<Map<String, Object?>> messages, String locale);
}

class SupabaseAdvisorBackend implements AdvisorBackend {
  @override
  Future<AdvisorReply> send(List<Map<String, Object?>> messages, String locale) async {
    try {
      final r = await Supabase.instance.client.functions.invoke(
        'advisor',
        body: {'messages': messages, 'locale': locale},
      );
      final j = r.data as Map;
      return AdvisorReply(
        content: [for (final b in j['content'] as List) Map<String, Object?>.from(b as Map)],
        stopReason: j['stop_reason'] as String?,
        quotaLeft: (j['quota_left'] as num?)?.toInt(),
      );
    } on FunctionException catch (e) {
      final code = e.details is Map ? (e.details as Map)['error'] : null;
      throw AdvisorException(switch ((e.status, code)) {
        (401, _) => AdvisorFailure.signIn,
        (429, _) => AdvisorFailure.dailyLimit,
        (413, _) => AdvisorFailure.tooLong,
        (503, 'not_configured') => AdvisorFailure.notConfigured,
        (503, _) => AdvisorFailure.busy,
        _ => AdvisorFailure.network,
      });
    } on AdvisorException {
      rethrow;
    } catch (_) {
      throw const AdvisorException(AdvisorFailure.network);
    }
  }
}

final advisorBackendProvider = Provider<AdvisorBackend>((ref) => SupabaseAdvisorBackend());

/// What the chat screen shows.
sealed class ChatItem {
  const ChatItem();
}

class UserText extends ChatItem {
  const UserText(this.text);
  final String text;
}

class AdvisorText extends ChatItem {
  const AdvisorText(this.text);
  final String text;
}

/// The model offered a consultation with an engineer.
class ReferralOffer extends ChatItem {
  const ReferralOffer(this.topic, this.summary);
  final ConsultTopic topic;
  final String summary;
}

enum AdvisorNotice { refused, unfinished, cutShort }

class NoticeItem extends ChatItem {
  const NoticeItem(this.notice);
  final AdvisorNotice notice;
}

class FailureItem extends ChatItem {
  const FailureItem(this.failure);
  final AdvisorFailure failure;
}

class AdvisorChatState {
  const AdvisorChatState({this.items = const [], this.messages = const [], this.busy = false, this.quotaLeft});
  final List<ChatItem> items;

  /// The exact conversation sent to the server, assistant turns unchanged
  /// (their thinking blocks must go back as they came).
  final List<Map<String, Object?>> messages;
  final bool busy;
  final int? quotaLeft;

  /// The server takes at most 80 messages; leave room for a tool round.
  bool get full => messages.length >= 70;

  AdvisorChatState copyWith({
    List<ChatItem>? items,
    List<Map<String, Object?>>? messages,
    bool? busy,
    int? quotaLeft,
  }) => AdvisorChatState(
    items: items ?? this.items,
    messages: messages ?? this.messages,
    busy: busy ?? this.busy,
    quotaLeft: quotaLeft ?? this.quotaLeft,
  );
}

/// Builds the toolbox from what the farm screens already use.
final advisorToolboxProvider = FutureProvider<AdvisorToolbox>((ref) async {
  final snap = await ref.watch(knowledgeProvider.future);
  return AdvisorToolbox(
    snapshot: snap,
    farms: ref.watch(farmRecordsProvider),
    irrigation: (id) => ref.read(farmScheduleProvider(id).future),
    fertilizer: (id) async {
      final r = await ref.read(fertilizerPlanProvider(id).future);
      return (plan: r.plan, reason: r.reason);
    },
  );
});

final advisorChatProvider = NotifierProvider<AdvisorChat, AdvisorChatState>(AdvisorChat.new);

/// The conversation loop: send, run the tools the model asks for on the
/// phone, send their results back, until the model answers in text.
class AdvisorChat extends Notifier<AdvisorChatState> {
  static const maxToolRounds = 8;

  @override
  AdvisorChatState build() => const AdvisorChatState();

  void reset() => state = const AdvisorChatState();

  Future<void> ask(String text, {required String locale}) async {
    final q = text.trim();
    if (q.isEmpty || state.busy || state.full) return;
    var messages = [
      ...state.messages,
      {'role': 'user', 'content': q},
    ];
    state = state.copyWith(items: [...state.items, UserText(q)], messages: messages, busy: true);
    final backend = ref.read(advisorBackendProvider);
    try {
      final tools = await ref.read(advisorToolboxProvider.future);
      for (var round = 0; round <= maxToolRounds; round++) {
        final reply = await backend.send(messages, locale);
        messages = [
          ...messages,
          {'role': 'assistant', 'content': reply.content},
        ];
        final shown = <ChatItem>[
          for (final b in reply.content)
            if (b['type'] == 'text' && (b['text'] as String? ?? '').trim().isNotEmpty)
              AdvisorText((b['text'] as String).trim()),
        ];
        final results = <Map<String, Object?>>[];
        if (reply.stopReason == 'tool_use') {
          for (final b in reply.content.where((b) => b['type'] == 'tool_use')) {
            final name = b['name'] as String;
            final input = Map<String, Object?>.from((b['input'] as Map?) ?? const {});
            if (name == 'refer_to_engineer') {
              final topic =
                  ConsultTopic.values.where((t) => t.name == input['topic']).firstOrNull ?? ConsultTopic.other;
              shown.add(ReferralOffer(topic, (input['summary'] as String? ?? '').trim()));
            }
            results.add({
              'type': 'tool_result',
              'tool_use_id': b['id'],
              'content': [
                {'type': 'text', 'text': _json(await tools.run(name, input))},
              ],
            });
          }
        }
        final last = round == maxToolRounds && results.isNotEmpty;
        state = state.copyWith(
          items: [
            ...state.items,
            ...shown,
            if (reply.stopReason == 'refusal') const NoticeItem(AdvisorNotice.refused),
            if (reply.stopReason == 'max_tokens') const NoticeItem(AdvisorNotice.cutShort),
            if (last) const NoticeItem(AdvisorNotice.unfinished),
          ],
          messages: messages,
          quotaLeft: reply.quotaLeft,
        );
        if (results.isEmpty || last) break;
        messages = [
          ...messages,
          {'role': 'user', 'content': results},
        ];
      }
      // A turn that ended mid tool-round leaves an assistant tool_use without
      // its results; drop that tail so the next question is valid.
      if (messages.isNotEmpty && messages.last['role'] == 'assistant' && _hasToolUse(messages.last)) {
        messages = messages.sublist(0, messages.length - 1);
      }
      state = state.copyWith(messages: messages, busy: false);
    } on AdvisorException catch (e) {
      // The failed question is not kept in the conversation sent next time.
      state = state.copyWith(
        items: [...state.items, FailureItem(e.failure)],
        messages: _trimToLastAnswer(messages),
        busy: false,
      );
    }
  }

  static bool _hasToolUse(Map<String, Object?> m) =>
      m['content'] is List && (m['content'] as List).any((b) => b is Map && b['type'] == 'tool_use');

  /// The conversation up to the last complete answer (assistant text after
  /// a plain user question), so a retry starts clean.
  static List<Map<String, Object?>> _trimToLastAnswer(List<Map<String, Object?>> ms) {
    for (var i = ms.length - 1; i >= 0; i--) {
      if (ms[i]['role'] == 'assistant' && !_hasToolUse(ms[i])) return ms.sublist(0, i + 1);
    }
    return const [];
  }
}

/// Tool results as JSON, without null fields.
String _json(Object? v) => jsonEncode(_strip(v));

Object? _strip(Object? v) => switch (v) {
  Map() => {
    for (final e in v.entries)
      if (e.value != null) '${e.key}': _strip(e.value),
  },
  List() => [for (final x in v) _strip(x)],
  _ => v,
};
