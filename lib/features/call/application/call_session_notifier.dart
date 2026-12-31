import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/features/call/data/call_connection.dart';
import 'package:wellow_app/features/call/data/call_message.dart';
import 'package:wellow_app/features/call/data/fake_call_connection.dart';

/// 통화마다 새 연결을 만든다. LiveKit 연결을 만들기 전까지는 가짜 연결을 쓴다.
final callConnectionFactoryProvider = Provider<CallConnection Function()>(
  (ref) => FakeCallConnection.new,
);

/// 통화 상태는 여기 한 곳에서만 바꾼다. 화면이 다시 그려져도 통화가 끊기지 않게 위젯이 아니라
/// Provider에 둔다(컨벤션 5절).
final callSessionProvider = NotifierProvider<CallSessionNotifier, CallSession>(
  CallSessionNotifier.new,
);

enum CallPhase {
  idle,

  /// 방에 들어가는 중(F4-03). `call.ready`를 받으면 [inCall]이 된다.
  connecting,
  inCall,

  /// 마무리 중(F4-05). 제안 카드가 여기서 나온다.
  wrapUp,

  /// `call.closed`를 받음(F4-06).
  closed,

  /// `call.closed` 없이 방에서 나가짐(F4-08).
  dropped,
}

enum CallSpeaker { welly, user }

/// 자막 한 줄. 웰리는 한 차례의 문장을 이어 붙이고, 사용자는 받아쓴 전체로 바꾼다.
class CallLine {
  const CallLine({required this.turnId, required this.speaker, required this.text});

  final int turnId;
  final CallSpeaker speaker;
  final String text;
}

class CallSession {
  const CallSession({
    this.phase = CallPhase.idle,
    this.callId,
    this.remainingSec,
    this.tone,
    this.isReconnecting = false,
    this.isMuted = false,
    this.isUserSpeaking = false,
    this.isWellySpeaking = false,
    this.lines = const [],
    this.proposal,
    this.lastProposalResult,
    this.closed,
    this.lastErrorCode,
  });

  final CallPhase phase;
  final String? callId;

  /// 마지막 `call.ready`가 알려 준 남은 시간. 화면은 이 값으로 시계를 맞추고 스스로 센다.
  final int? remainingSec;
  final String? tone;
  final bool isReconnecting;
  final bool isMuted;
  final bool isUserSpeaking;
  final bool isWellySpeaking;

  /// 차례(turnId) 순서. 같은 차례에서는 사용자 말이 웰리 답보다 먼저다.
  final List<CallLine> lines;

  /// 지금 떠 있는 제안 카드. 한 번에 한 장.
  final WellyProposal? proposal;
  final WellyProposalResult? lastProposalResult;
  final CallClosed? closed;
  final String? lastErrorCode;

  CallSession copyWith({
    CallPhase? phase,
    String? callId,
    int? remainingSec,
    String? tone,
    bool? isReconnecting,
    bool? isMuted,
    bool? isUserSpeaking,
    bool? isWellySpeaking,
    List<CallLine>? lines,
    WellyProposal? Function()? proposal,
    WellyProposalResult? lastProposalResult,
    CallClosed? closed,
    String? lastErrorCode,
  }) => CallSession(
    phase: phase ?? this.phase,
    callId: callId ?? this.callId,
    remainingSec: remainingSec ?? this.remainingSec,
    tone: tone ?? this.tone,
    isReconnecting: isReconnecting ?? this.isReconnecting,
    isMuted: isMuted ?? this.isMuted,
    isUserSpeaking: isUserSpeaking ?? this.isUserSpeaking,
    isWellySpeaking: isWellySpeaking ?? this.isWellySpeaking,
    lines: lines ?? this.lines,
    proposal: proposal == null ? this.proposal : proposal(),
    lastProposalResult: lastProposalResult ?? this.lastProposalResult,
    closed: closed ?? this.closed,
    lastErrorCode: lastErrorCode ?? this.lastErrorCode,
  );
}

class CallSessionNotifier extends Notifier<CallSession> {
  CallConnection? _connection;
  final _subscriptions = <StreamSubscription<Object>>[];

  /// 웰리 문장은 차례마다 sentenceId 순서로 모은다. 같은 문장이 두 번 와도 한 번만 넣는다.
  final _wellySentences = <int, Map<int, String>>{};
  final _userTexts = <int, String>{};

  /// 최종 자막을 받은 차례. 그 뒤에 늦게 온 중간 자막은 버린다.
  final _finalUserTurns = <int>{};

  /// 처리가 끝난 카드의 마지막 revision. 같은 카드가 다시 와도 다시 띄우지 않는다.
  final _handledProposals = <String, int>{};

  @override
  CallSession build() {
    ref.onDispose(_release);
    return const CallSession();
  }

  bool get _isActive => switch (state.phase) {
    CallPhase.connecting || CallPhase.inCall || CallPhase.wrapUp => true,
    CallPhase.idle || CallPhase.closed || CallPhase.dropped => false,
  };

  /// `POST /v1/calls`에서 받은 [url]과 [token]으로 통화를 시작한다. 통화 중이면 아무것도 안 한다.
  Future<void> start({required String url, required String token}) async {
    if (_isActive) return;
    // 기다리기 전에 바로 연결 중으로 바꿔야, 버튼을 빠르게 두 번 눌러도 연결이 하나만 생긴다.
    state = const CallSession(phase: CallPhase.connecting);
    _wellySentences.clear();
    _userTexts.clear();
    _finalUserTurns.clear();
    _handledProposals.clear();
    await _release();

    final connection = ref.read(callConnectionFactoryProvider)();
    _connection = connection;
    // 방에 들어가기 전에 메시지 받을 준비를 한다(API 명세 3.2절).
    _subscriptions
      ..add(connection.messages.listen(_onMessage))
      ..add(connection.linkStates.listen(_onLinkState));
    try {
      // 연결이 생기기 전에 누른 음소거도 새 연결에 적용한다.
      // 적용하지 못하면 마이크가 켜진 채 들어가게 되니 방에 들어가지 않는다.
      if (state.isMuted) await connection.setMicrophoneMuted(isMuted: true);
      await connection.connect(url: url, token: token);
    } on Exception {
      // 토큰을 받고도 방에 못 들어가면 끊긴 통화처럼 텍스트 회고로 안내한다(API 명세 3.8절).
      // 그사이 끝났거나 새 통화가 시작됐으면 그 통화는 건드리지 않는다.
      if (identical(_connection, connection) && _isActive) unawaited(_drop());
    }
  }

  /// 제안 카드의 버튼을 눌렀을 때만 부른다.
  void respondToProposal(ProposalAction action) {
    final proposal = state.proposal;
    if (proposal == null) return;
    _connection?.send(
      UserProposalResponse(
        proposalId: proposal.proposalId,
        revision: proposal.revision,
        action: action,
      ),
    );
  }

  /// 상태를 먼저 바꿔야, 연결이 아직 없을 때 누른 음소거도 [start]가 새 연결에 적용한다.
  Future<void> setMuted({required bool isMuted}) async {
    final connection = _connection;
    final wasMuted = state.isMuted;
    state = state.copyWith(isMuted: isMuted);
    if (connection == null) return;
    try {
      await connection.setMicrophoneMuted(isMuted: isMuted);
    } on Exception {
      // 마이크가 바뀌지 않았으니 화면도 되돌린다. 그사이 다시 눌렀거나 연결이 바뀌었으면 건드리지 않는다.
      if (identical(_connection, connection) && state.isMuted == isMuted) {
        state = state.copyWith(isMuted: wasMuted);
      }
    }
  }

  /// 끝내기를 서버에 알린다. 통화는 서버의 `call.closed`를 받아야 끝난다.
  void end(CallEndReason reason) => _connection?.send(CallEnd(reason: reason));

  void _onMessage(CallMessage message) {
    switch (message) {
      case CallReady(:final callId, :final remainingSec, :final wrapupInSec, :final tone):
        // 다시 붙었을 때도 온다. 마무리 시간이 지났으면 마무리 중으로 둔다.
        final isWrapUp = state.phase == CallPhase.wrapUp || wrapupInSec == 0;
        state = state.copyWith(
          phase: isWrapUp ? CallPhase.wrapUp : CallPhase.inCall,
          callId: callId,
          remainingSec: remainingSec,
          tone: tone,
          isReconnecting: false,
        );
      case UserSpeech(:final isSpeaking):
        state = state.copyWith(isUserSpeaking: isSpeaking);
      case UserTranscript(:final turnId, :final text, :final isFinal):
        if (!isFinal && _finalUserTurns.contains(turnId)) return;
        if (isFinal) _finalUserTurns.add(turnId);
        _userTexts[turnId] = text;
        state = state.copyWith(lines: _buildLines());
      case WellySentence(:final turnId, :final sentenceId, :final text):
        final sentences = _wellySentences[turnId] ??= {};
        // 이미 받은 문장이 다시 오면(다시 붙었을 때 등) 말하는 중으로 되돌리지 않는다.
        if (sentences[sentenceId] == text) return;
        sentences[sentenceId] = text;
        state = state.copyWith(isWellySpeaking: true, lines: _buildLines());
      case WellyTurnEnd() || WellyStopped():
        state = state.copyWith(isWellySpeaking: false);
      case CallWrapup():
        state = state.copyWith(phase: CallPhase.wrapUp);
      case WellyProposal():
        // 같은 카드는 revision이 올라간 것만 받는다. 다시 붙었을 때 같은 카드가 또 와도 그대로 둔다.
        if ((_handledProposals[message.proposalId] ?? -1) >= message.revision) return;
        final current = state.proposal;
        if (current == null ||
            current.proposalId != message.proposalId ||
            message.revision > current.revision) {
          state = state.copyWith(proposal: () => message);
        }
      case WellyProposalResult(:final proposalId):
        if (state.proposal case final shown? when shown.proposalId == proposalId) {
          _handledProposals[proposalId] = shown.revision;
        }
        state = state.copyWith(
          lastProposalResult: message,
          proposal: state.proposal?.proposalId == proposalId ? () => null : null,
        );
      case CallClosed():
        state = state.copyWith(
          phase: CallPhase.closed,
          closed: message,
          isReconnecting: false,
          isUserSpeaking: false,
          isWellySpeaking: false,
          proposal: () => null,
        );
        unawaited(_release());
      case CallError(:final code):
        state = state.copyWith(lastErrorCode: code);
    }
  }

  void _onLinkState(CallLinkState link) {
    switch (link) {
      case CallLinkState.connected:
        state = state.copyWith(isReconnecting: false);
      case CallLinkState.reconnecting:
        state = state.copyWith(isReconnecting: true);
      case CallLinkState.disconnected:
        if (_isActive) unawaited(_drop());
    }
  }

  List<CallLine> _buildLines() {
    final turnIds = {..._userTexts.keys, ..._wellySentences.keys}.toList()..sort();
    return [
      for (final turnId in turnIds) ...[
        if (_userTexts[turnId] case final text?)
          CallLine(turnId: turnId, speaker: CallSpeaker.user, text: text),
        if (_wellySentences[turnId] case final sentences?)
          CallLine(
            turnId: turnId,
            speaker: CallSpeaker.welly,
            text: (sentences.keys.toList()..sort()).map((id) => sentences[id]).join('\n'),
          ),
      ],
    ];
  }

  Future<void> _drop() async {
    state = state.copyWith(
      phase: CallPhase.dropped,
      isReconnecting: false,
      isUserSpeaking: false,
      isWellySpeaking: false,
      // 다시 붙으면 서버가 떠 있던 카드를 다시 보낸다(API 명세 3.2절).
      proposal: () => null,
    );
    await _release();
  }

  Future<void> _release() async {
    final subscriptions = [..._subscriptions];
    _subscriptions.clear();
    final connection = _connection;
    _connection = null;
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
    await connection?.disconnect();
  }
}
