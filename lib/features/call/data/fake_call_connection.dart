import 'dart:async';

import 'package:wellow_app/features/call/data/call_connection.dart';
import 'package:wellow_app/features/call/data/call_message.dart';

/// 서버 없이 통화 화면을 만들고 볼 수 있게, 정해진 순서대로 웰리 메시지를 흘려 주는 가짜 연결.
/// 대화는 Figma F4-04a, 제안 카드는 API 명세 3.4절 예시를 쓴다. 소리는 내지 않는다.
class FakeCallConnection implements CallConnection {
  FakeCallConnection({List<FakeCallStep>? script, this.replyDelay = const Duration(seconds: 1)})
    : _script = script ?? sampleScript;

  /// 앱이 보낸 메시지에 웰리가 답하기까지 걸리는 시간.
  final Duration replyDelay;

  final List<FakeCallStep> _script;
  final _messages = StreamController<CallMessage>.broadcast();
  final _linkStates = StreamController<CallLinkState>.broadcast();
  final _timers = <Timer>[];

  /// 앱이 보낸 메시지. 테스트에서 확인한다.
  final sent = <CallClientMessage>[];
  var isMuted = false;
  var _isClosed = false;

  static const sampleCallId = 'fake-call';

  static final sampleProposal = WellyProposal.fromJson(const {
    'v': 1,
    'type': 'welly.proposal',
    'proposalId': '7b0e3c1a-0b1e-4b62-9d6e-0f0f5f6a1c11',
    'revision': 0,
    'routineId': '1c9f4a52-6e0b-4e0c-8a43-5b7f0d2c9e21',
    'routineName': '독서',
    'unitLabel': '분',
    'proposalType': 'down',
    'path': 'immediate',
    'fromTarget': 20,
    'toTarget': 10,
    'durationKind': 'this_week',
    'startsOn': '2026-12-25',
    'untilDate': '2026-12-27',
  });

  static final sampleScript = <FakeCallStep>[
    // 플러스·체험 통화: 5분, 4분 30초에 마무리 시작(정책서 POL-06).
    const FakeCallStep(
      Duration(milliseconds: 500),
      CallReady(callId: sampleCallId, remainingSec: 300, wrapupInSec: 270, tone: 'friendly'),
    ),
    const FakeCallStep(
      Duration(milliseconds: 500),
      WellySentence(turnId: 0, sentenceId: 0, text: '조이야, 오늘 하루는 어땠어?'),
    ),
    const FakeCallStep(Duration(seconds: 2), WellyTurnEnd(turnId: 0)),
    ..._userTurn(1, '좀 바빴어. 그래도 책은 읽었어.'),
    ..._wellyTurn(1, ['바쁜데도 책을 펼쳤구나.', '오늘은 얼마나 읽었어?']),
    ..._userTurn(2, '점심 먹고 10분 정도 읽었어.'),
    ..._wellyTurn(2, ['잠깐이라도 시간을 냈네!', '읽고 나니까 기분은 어땠어?']),
    ..._userTurn(3, '머리가 좀 맑아졌어.'),
    const FakeCallStep(Duration(seconds: 1), CallWrapup()),
    // 명세에서 카드는 웰리의 마무리 차례가 끝난 뒤에 나온다. 마무리 대사는 Figma에 없어 비워 둔다.
    const FakeCallStep(Duration(seconds: 1), WellyTurnEnd(turnId: 3)),
    if (sampleProposal case final proposal?) FakeCallStep(Duration.zero, proposal),
  ];

  static List<FakeCallStep> _userTurn(int turnId, String text) => [
    FakeCallStep(const Duration(seconds: 1), UserSpeech(turnId: turnId, isSpeaking: true)),
    FakeCallStep(
      const Duration(seconds: 1),
      UserTranscript(turnId: turnId, text: text.substring(0, text.length ~/ 2), isFinal: false),
    ),
    FakeCallStep(const Duration(seconds: 1), UserSpeech(turnId: turnId, isSpeaking: false)),
    FakeCallStep(
      const Duration(milliseconds: 300),
      UserTranscript(turnId: turnId, text: text, isFinal: true),
    ),
  ];

  static List<FakeCallStep> _wellyTurn(int turnId, List<String> sentences) => [
    for (final (index, text) in sentences.indexed)
      FakeCallStep(
        const Duration(milliseconds: 700),
        WellySentence(turnId: turnId, sentenceId: index, text: text),
      ),
    FakeCallStep(const Duration(seconds: 2), WellyTurnEnd(turnId: turnId)),
  ];

  @override
  Stream<CallMessage> get messages => _messages.stream;

  @override
  Stream<CallLinkState> get linkStates => _linkStates.stream;

  @override
  Future<void> connect({required String url, required String token}) async {
    _linkStates.add(CallLinkState.connected);
    var delay = Duration.zero;
    for (final step in _script) {
      delay += step.delay;
      _timers.add(Timer(delay, () => _emit(step.message)));
    }
  }

  @override
  void send(CallClientMessage message) {
    if (_isClosed) return;
    sent.add(message);
    switch (message) {
      case UserProposalResponse(:final proposalId, :final action):
        _reply(
          WellyProposalResult(
            proposalId: proposalId,
            status: action == ProposalAction.accept
                ? ProposalStatus.accepted
                : ProposalStatus.rejected,
            adjustmentId: action == ProposalAction.accept ? 'fake-adjustment' : null,
          ),
        );
        _reply(
          const CallClosed(reason: CallCloseReason.completed, suggestText: false),
          after: replyDelay * 2,
        );
      case CallEnd(:final reason):
        _reply(
          CallClosed(
            reason: reason == CallEndReason.userHangup
                ? CallCloseReason.userHangup
                : CallCloseReason.switchToText,
            suggestText: reason == CallEndReason.switchToText,
          ),
        );
    }
  }

  @override
  Future<void> setMicrophoneMuted({required bool isMuted}) async => this.isMuted = isMuted;

  @override
  Future<void> disconnect() async {
    if (_isClosed) return;
    _isClosed = true;
    for (final timer in _timers) {
      timer.cancel();
    }
    _linkStates.add(CallLinkState.disconnected);
    await _messages.close();
    await _linkStates.close();
  }

  /// 인터넷이 잠깐 끊겼다가 다시 붙는 상황을 흉내 낸다. 다시 붙으면 서버는 `call.ready`를 다시 보낸다.
  void simulateReconnect({required CallReady ready}) {
    _linkStates.add(CallLinkState.reconnecting);
    _timers.add(
      Timer(replyDelay, () {
        _linkStates.add(CallLinkState.connected);
        _emit(ready);
      }),
    );
  }

  /// `call.closed` 없이 방에서 나가지는 상황(F4-08).
  void simulateDrop() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _linkStates.add(CallLinkState.disconnected);
  }

  void _reply(CallMessage message, {Duration? after}) =>
      _timers.add(Timer(after ?? replyDelay, () => _emit(message)));

  void _emit(CallMessage message) {
    if (_isClosed) return;
    _messages.add(message);
    if (message is CallClosed) {
      for (final timer in _timers) {
        timer.cancel();
      }
      _timers.add(Timer(Duration.zero, () => _linkStates.add(CallLinkState.disconnected)));
    }
  }
}

/// 앞 단계에서 [delay]만큼 지난 뒤 [message]를 보낸다.
class FakeCallStep {
  const FakeCallStep(this.delay, this.message);

  final Duration delay;
  final CallMessage message;
}
