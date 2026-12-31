import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wellow_app/features/call/application/call_session_notifier.dart';
import 'package:wellow_app/features/call/data/call_message.dart';
import 'package:wellow_app/features/call/data/fake_call_connection.dart';

// 가짜 연결은 Timer로 메시지를 보내므로, 시간을 마음대로 돌릴 수 있는 testWidgets 안에서 확인한다.
void main() {
  late ProviderContainer container;
  late FakeCallConnection connection;

  ProviderContainer createContainer(FakeCallConnection fake) {
    connection = fake;
    final container = ProviderContainer(
      overrides: [callConnectionFactoryProvider.overrideWithValue(() => fake)],
    );
    addTearDown(container.dispose);
    return container;
  }

  CallSession session() => container.read(callSessionProvider);
  CallSessionNotifier notifier() => container.read(callSessionProvider.notifier);
  Future<void> start() => notifier().start(url: 'wss://fake', token: 'fake');

  // 0초 Timer는 시간을 조금이라도 돌려야 실행된다.
  const tick = Duration(milliseconds: 1);
  const ready = CallReady(callId: 'c1', remainingSec: 300, wrapupInSec: 240, tone: 'friendly');
  FakeCallStep now(CallMessage message) => FakeCallStep(Duration.zero, message);

  testWidgets('예시 통화를 끝까지 흘리면 자막이 차례대로 쌓이고 마무리에 제안 카드가 뜬다', (tester) async {
    container = createContainer(FakeCallConnection());
    await start();
    expect(session().phase, CallPhase.connecting);

    await tester.pump(const Duration(seconds: 1));
    expect(session().phase, CallPhase.inCall);
    expect(session().remainingSec, 300);

    await tester.pump(const Duration(minutes: 1));
    expect(session().phase, CallPhase.wrapUp);
    expect(session().lines.map((line) => (line.speaker, line.text)), [
      (CallSpeaker.welly, '조이야, 오늘 하루는 어땠어?'),
      (CallSpeaker.user, '좀 바빴어. 그래도 책은 읽었어.'),
      (CallSpeaker.welly, '바쁜데도 책을 펼쳤구나.\n오늘은 얼마나 읽었어?'),
      (CallSpeaker.user, '점심 먹고 10분 정도 읽었어.'),
      (CallSpeaker.welly, '잠깐이라도 시간을 냈네!\n읽고 나니까 기분은 어땠어?'),
      (CallSpeaker.user, '머리가 좀 맑아졌어.'),
    ]);
    expect(session().proposal?.routineName, '독서');

    notifier().respondToProposal(ProposalAction.accept);
    final sent = connection.sent.single as UserProposalResponse;
    expect(
      (sent.proposalId, sent.revision, sent.action),
      ('7b0e3c1a-0b1e-4b62-9d6e-0f0f5f6a1c11', 0, ProposalAction.accept),
    );

    await tester.pump(const Duration(seconds: 1));
    expect(session().proposal, isNull);
    expect(session().lastProposalResult?.status, ProposalStatus.accepted);

    await tester.pump(const Duration(seconds: 2));
    expect(session().phase, CallPhase.closed);
    expect(session().closed?.reason, CallCloseReason.completed);
  });

  testWidgets('시작을 빠르게 두 번 불러도 연결은 하나만 만든다', (tester) async {
    final made = <FakeCallConnection>[];
    container = ProviderContainer(
      overrides: [
        callConnectionFactoryProvider.overrideWithValue(() {
          final fake = FakeCallConnection(script: [now(ready)]);
          made.add(fake);
          return fake;
        }),
      ],
    );
    addTearDown(container.dispose);

    await Future.wait([start(), start()]);
    await tester.pump(tick);

    expect(made, hasLength(1));
    expect(session().phase, CallPhase.inCall);
  });

  testWidgets('사용자 자막이 웰리 답보다 늦게 와도 차례 순서로 놓인다', (tester) async {
    container = createContainer(
      FakeCallConnection(
        script: [
          now(ready),
          now(const WellySentence(turnId: 1, sentenceId: 0, text: '그랬구나.')),
          now(const UserTranscript(turnId: 1, text: '바빴어', isFinal: false)),
          now(const UserTranscript(turnId: 1, text: '바빴어. 그래도 읽었어.', isFinal: true)),
        ],
      ),
    );
    await start();
    await tester.pump(tick);

    expect(session().lines.map((line) => line.text), ['바빴어. 그래도 읽었어.', '그랬구나.']);
  });

  testWidgets('같은 메시지를 두 번 받아도 한 번 받은 것과 같다', (tester) async {
    const sentence = WellySentence(turnId: 0, sentenceId: 0, text: '안녕');
    container = createContainer(
      FakeCallConnection(
        script: [
          now(ready),
          now(sentence),
          now(ready),
          now(sentence),
          if (FakeCallConnection.sampleProposal case final proposal?) ...[
            now(proposal),
            now(proposal),
          ],
        ],
      ),
    );
    await start();
    await tester.pump(tick);

    expect(session().phase, CallPhase.inCall);
    expect(session().lines.single.text, '안녕');
    expect(session().proposal?.revision, 0);
  });

  testWidgets('같은 카드의 revision이 올라가면 새 카드로 바꾸고, 다른 카드 결과는 무시한다', (tester) async {
    final base = FakeCallConnection.sampleProposal;
    if (base == null) fail('예시 카드를 읽지 못함');
    final revised = WellyProposal(
      proposalId: base.proposalId,
      revision: 1,
      routineId: base.routineId,
      routineName: base.routineName,
      unitLabel: base.unitLabel,
      proposalType: base.proposalType,
      path: base.path,
      fromTarget: base.fromTarget,
      toTarget: 5,
      durationKind: DurationKind.customDate,
      startsOn: base.startsOn,
      untilDate: '2026-12-31',
    );
    container = createContainer(
      FakeCallConnection(
        script: [
          now(ready),
          now(base),
          now(revised),
          now(base),
          now(
            const WellyProposalResult(
              proposalId: 'other',
              status: ProposalStatus.accepted,
              adjustmentId: 'a',
            ),
          ),
        ],
      ),
    );
    await start();
    await tester.pump(tick);

    expect(session().proposal?.revision, 1);
    expect(session().proposal?.toTarget, 5);
  });

  testWidgets('위기 발화로 카드를 거두면(withdrawn) 카드가 사라진다', (tester) async {
    final proposal = FakeCallConnection.sampleProposal;
    if (proposal == null) fail('예시 카드를 읽지 못함');
    container = createContainer(
      FakeCallConnection(
        script: [
          now(ready),
          now(proposal),
          now(
            WellyProposalResult(
              proposalId: proposal.proposalId,
              status: ProposalStatus.withdrawn,
              adjustmentId: null,
            ),
          ),
        ],
      ),
    );
    await start();
    await tester.pump(tick);

    expect(session().proposal, isNull);
    expect(session().lastProposalResult?.status, ProposalStatus.withdrawn);
  });

  testWidgets('다시 붙었을 때 마무리 시간이 지났으면 마무리 중이 된다', (tester) async {
    container = createContainer(FakeCallConnection(script: [now(ready)]));
    await start();
    await tester.pump(tick);

    connection.simulateReconnect(
      ready: const CallReady(callId: 'c1', remainingSec: 40, wrapupInSec: 0, tone: 'friendly'),
    );
    await tester.pump(tick);
    expect(session().isReconnecting, isTrue);

    await tester.pump(const Duration(seconds: 1));
    expect(session().isReconnecting, isFalse);
    expect(session().phase, CallPhase.wrapUp);
    expect(session().remainingSec, 40);
  });

  testWidgets('call.closed 없이 방에서 나가지면 끊긴 통화가 된다', (tester) async {
    container = createContainer(FakeCallConnection(script: [now(ready)]));
    await start();
    await tester.pump(tick);

    connection.simulateDrop();
    await tester.pump(tick);
    expect(session().phase, CallPhase.dropped);
    expect(session().closed, isNull);
  });

  testWidgets('끊기를 누르면 서버의 call.closed를 받고 끝난다', (tester) async {
    container = createContainer(FakeCallConnection(script: [now(ready)]));
    await start();
    await tester.pump(tick);

    notifier().end(CallEndReason.userHangup);
    expect(session().phase, CallPhase.inCall);

    await tester.pump(const Duration(seconds: 1));
    expect(session().phase, CallPhase.closed);
    expect(session().closed?.reason, CallCloseReason.userHangup);
  });

  testWidgets('텍스트로 바꾸면 텍스트 회고를 권하며 끝난다', (tester) async {
    container = createContainer(FakeCallConnection(script: [now(ready)]));
    await start();
    await tester.pump(tick);

    notifier().end(CallEndReason.switchToText);
    await tester.pump(const Duration(seconds: 1));
    expect(session().closed?.reason, CallCloseReason.switchToText);
    expect(session().closed?.suggestText, isTrue);
  });

  testWidgets('음소거하면 마이크를 끄고 상태에 남긴다', (tester) async {
    container = createContainer(FakeCallConnection(script: [now(ready)]));
    await start();
    await tester.pump(tick);

    await notifier().setMuted(isMuted: true);
    expect(connection.isMuted, isTrue);
    expect(session().isMuted, isTrue);
  });

  testWidgets('통화 중에 다시 시작해도 새 연결을 만들지 않는다', (tester) async {
    var created = 0;
    container = ProviderContainer(
      overrides: [
        callConnectionFactoryProvider.overrideWithValue(() {
          created++;
          return FakeCallConnection(script: [now(ready)]);
        }),
      ],
    );
    addTearDown(container.dispose);

    await start();
    await tester.pump(tick);
    await start();
    expect(created, 1);
  });

  testWidgets('웰리 문장이 오면 말하는 중, 차례가 끝나거나 멈추면 말하지 않는 중이다', (tester) async {
    container = createContainer(
      FakeCallConnection(
        script: [
          now(ready),
          const FakeCallStep(
            Duration(seconds: 1),
            WellySentence(turnId: 0, sentenceId: 0, text: '안녕'),
          ),
          const FakeCallStep(
            Duration(seconds: 1),
            WellyStopped(turnId: 0, reason: WellyStopReason.bargeIn),
          ),
        ],
      ),
    );
    await start();
    await tester.pump(const Duration(seconds: 1));
    expect(session().isWellySpeaking, isTrue);

    await tester.pump(const Duration(seconds: 1));
    expect(session().isWellySpeaking, isFalse);
    // 끼어들어 멈춰도 사용자가 들은 문장은 자막에 남는다.
    expect(session().lines.single.text, '안녕');
  });

  testWidgets('방에 들어가지 못하면 연결 중에 머무르지 않고 끊김이 된다', (tester) async {
    final failing = _JoinFailingConnection();
    final connections = <FakeCallConnection>[
      failing,
      FakeCallConnection(script: [now(ready)]),
    ];
    container = ProviderContainer(
      overrides: [callConnectionFactoryProvider.overrideWithValue(() => connections.removeAt(0))],
    );
    addTearDown(container.dispose);
    await start();
    expect(session().phase, CallPhase.dropped);
    // 구독 해제는 실제 시간이 조금 흘러야 끝나므로, 정리가 끝날 때까지 실제로 잠깐 기다린다.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(failing.isDisconnected, isTrue);

    // 끊긴 뒤에는 다시 시작할 수 있다.
    await start();
    await tester.pump(tick);
    expect(session().phase, CallPhase.inCall);
  });

  testWidgets('앞 통화의 연결이 늦게 실패해도 끝난 통화와 새 통화를 바꾸지 않는다', (tester) async {
    final slow = _SlowFailingConnection(
      script: [
        now(ready),
        now(const CallClosed(reason: CallCloseReason.completed, suggestText: false)),
      ],
    );
    final next = FakeCallConnection(script: [now(ready)]);
    final connections = <FakeCallConnection>[slow, next];
    container = ProviderContainer(
      overrides: [callConnectionFactoryProvider.overrideWithValue(() => connections.removeAt(0))],
    );
    addTearDown(container.dispose);

    final first = start();
    await tester.pump(tick);
    expect(session().phase, CallPhase.closed);

    await start();
    await tester.pump(tick);
    expect(session().phase, CallPhase.inCall);

    slow.failJoin();
    await first;
    await tester.pump(tick);
    expect(session().phase, CallPhase.inCall);
    expect(next.sent, isEmpty);
    notifier().end(CallEndReason.userHangup);
    expect(next.sent, hasLength(1), reason: '새 통화의 연결이 그대로 살아 있어야 한다');
  });

  testWidgets('끊긴 통화가 되면 떠 있던 제안 카드를 거둔다', (tester) async {
    final proposal = FakeCallConnection.sampleProposal;
    if (proposal == null) fail('예시 카드를 읽지 못함');
    container = createContainer(FakeCallConnection(script: [now(ready), now(proposal)]));
    await start();
    await tester.pump(tick);
    expect(session().proposal, isNotNull);

    connection.simulateDrop();
    await tester.pump(tick);
    expect(session().phase, CallPhase.dropped);
    expect(session().proposal, isNull);
  });

  testWidgets('최종 자막 뒤에 늦게 온 중간 자막으로 덮어쓰지 않는다', (tester) async {
    container = createContainer(
      FakeCallConnection(
        script: [
          now(ready),
          now(const UserTranscript(turnId: 1, text: '바빴어', isFinal: false)),
          now(const UserTranscript(turnId: 1, text: '바빴어. 그래도 읽었어.', isFinal: true)),
          now(const UserTranscript(turnId: 1, text: '바빴어', isFinal: false)),
        ],
      ),
    );
    await start();
    await tester.pump(tick);

    expect(session().lines.single.text, '바빴어. 그래도 읽었어.');
  });

  testWidgets('웰리 차례가 끝난 뒤 같은 문장이 다시 와도 말하는 중으로 바꾸지 않는다', (tester) async {
    const sentence = WellySentence(turnId: 0, sentenceId: 0, text: '안녕');
    container = createContainer(
      FakeCallConnection(
        script: [now(ready), now(sentence), now(const WellyTurnEnd(turnId: 0)), now(sentence)],
      ),
    );
    await start();
    await tester.pump(tick);

    expect(session().isWellySpeaking, isFalse);
    expect(session().lines.single.text, '안녕');
  });

  testWidgets('처리가 끝난 카드가 다시 와도 다시 띄우지 않는다', (tester) async {
    final proposal = FakeCallConnection.sampleProposal;
    if (proposal == null) fail('예시 카드를 읽지 못함');
    container = createContainer(
      FakeCallConnection(
        script: [
          now(ready),
          now(proposal),
          now(
            WellyProposalResult(
              proposalId: proposal.proposalId,
              status: ProposalStatus.withdrawn,
              adjustmentId: null,
            ),
          ),
          now(proposal),
        ],
      ),
    );
    await start();
    await tester.pump(tick);

    expect(session().proposal, isNull);
    notifier().respondToProposal(ProposalAction.accept);
    expect(connection.sent, isEmpty);
  });

  testWidgets('다시 붙는 중에 통화가 끝나면 다시 붙는 중 표시를 끈다', (tester) async {
    container = createContainer(
      FakeCallConnection(
        replyDelay: const Duration(seconds: 5),
        script: [
          now(ready),
          const FakeCallStep(
            Duration(seconds: 2),
            CallClosed(reason: CallCloseReason.completed, suggestText: false),
          ),
        ],
      ),
    );
    await start();
    await tester.pump(tick);
    connection.simulateReconnect(ready: ready);
    await tester.pump(tick);
    expect(session().isReconnecting, isTrue);

    await tester.pump(const Duration(seconds: 2));
    expect(session().phase, CallPhase.closed);
    expect(session().isReconnecting, isFalse);
  });

  testWidgets('연결이 생기기 전에 음소거하면 새 연결에도 음소거를 적용한다', (tester) async {
    container = createContainer(FakeCallConnection(script: [now(ready)]));
    final starting = start();
    await notifier().setMuted(isMuted: true);
    await starting;
    await tester.pump(tick);

    expect(session().isMuted, isTrue);
    expect(connection.isMuted, isTrue);
  });

  testWidgets('통화 중 음소거가 마이크에 적용되지 않으면 화면도 원래대로 되돌린다', (tester) async {
    final failing = _MuteFailingConnection(script: [now(ready)]);
    container = createContainer(failing);
    await start();
    await tester.pump(tick);
    expect(session().phase, CallPhase.inCall);

    failing.failMute = true;
    await notifier().setMuted(isMuted: true);

    // 마이크는 켜져 있으니 화면도 음소거로 보이면 안 된다.
    expect(session().isMuted, isFalse);
    expect(failing.isMuted, isFalse);
  });

  testWidgets('연결 전 음소거를 새 연결에 적용하지 못하면 연결 중에 멈추지 않고 끊긴 통화로 안내한다', (tester) async {
    final failing = _MuteFailingConnection(script: [now(ready)])..failMute = true;
    container = createContainer(failing);
    final starting = start();
    await notifier().setMuted(isMuted: true);
    await starting;
    await tester.pump(tick);

    // 음소거를 못 한 채로 방에 들어가면 사용자 몰래 마이크가 켜진다.
    expect(session().phase, CallPhase.dropped);
    expect(failing.isConnected, isFalse);
  });
}

/// 마이크 음소거를 바꾸다 실패하는 연결.
class _MuteFailingConnection extends FakeCallConnection {
  _MuteFailingConnection({super.script});

  bool failMute = false;
  bool isConnected = false;

  @override
  Future<void> connect({required String url, required String token}) async {
    isConnected = true;
    await super.connect(url: url, token: token);
  }

  @override
  Future<void> disconnect() async {
    isConnected = false;
    await super.disconnect();
  }

  @override
  Future<void> setMicrophoneMuted({required bool isMuted}) async {
    if (failMute) throw Exception('마이크 설정 실패');
    await super.setMicrophoneMuted(isMuted: isMuted);
  }
}

/// 방에 들어가는 동안 메시지는 흘리지만, 들어가기는 나중에 실패하는 연결.
class _SlowFailingConnection extends FakeCallConnection {
  _SlowFailingConnection({super.script});

  final _join = Completer<void>();

  void failJoin() => _join.completeError(Exception('방에 들어가지 못함'));

  @override
  Future<void> connect({required String url, required String token}) async {
    await super.connect(url: url, token: token);
    return _join.future;
  }
}

/// 방에 들어가다 실패하는 연결.
class _JoinFailingConnection extends FakeCallConnection {
  bool isDisconnected = false;

  @override
  Future<void> connect({required String url, required String token}) =>
      Future.error(Exception('방에 들어가지 못함'));

  @override
  Future<void> disconnect() async {
    isDisconnected = true;
    await super.disconnect();
  }
}
