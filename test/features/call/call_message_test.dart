import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wellow_app/features/call/data/call_message.dart';

void main() {
  CallMessage? parse(String json) => CallMessage.fromJson(jsonDecode(json));

  group('서버 메시지를 읽으면', () {
    test('call.ready', () {
      final message = parse(
        '{"v":1,"type":"call.ready","callId":"c1","remainingSec":300,"wrapupInSec":0,"tone":"friendly"}',
      );
      expect(message, isA<CallReady>());
      message as CallReady;
      expect((message.callId, message.remainingSec, message.wrapupInSec), ('c1', 300, 0));
    });

    test('user.speech는 started·stopped를 말하는 중인지로 바꾼다', () {
      expect(
        (parse(
          '{"v":1,"type":"user.speech","turnId":1,"state":"started"}',
        ) as UserSpeech).isSpeaking,
        isTrue,
      );
      expect(
        (parse(
          '{"v":1,"type":"user.speech","turnId":1,"state":"stopped"}',
        ) as UserSpeech).isSpeaking,
        isFalse,
      );
    });

    test('user.transcript, welly.sentence, welly.turn.end, welly.stopped', () {
      final transcript = parse(
        '{"v":1,"type":"user.transcript","turnId":2,"text":"응","final":true}',
      ) as UserTranscript;
      expect((transcript.turnId, transcript.text, transcript.isFinal), (2, '응', true));

      final sentence = parse(
        '{"v":1,"type":"welly.sentence","turnId":2,"sentenceId":1,"text":"좋아"}',
      ) as WellySentence;
      expect((sentence.turnId, sentence.sentenceId, sentence.text), (2, 1, '좋아'));

      expect(parse('{"v":1,"type":"welly.turn.end","turnId":2}'), isA<WellyTurnEnd>());
      expect(
        (parse(
          '{"v":1,"type":"welly.stopped","turnId":2,"reason":"barge_in"}',
        ) as WellyStopped).reason,
        WellyStopReason.bargeIn,
      );
    });

    test('API 명세 3.4절의 제안 카드 예시', () {
      final proposal = parse('''{
        "v": 1, "type": "welly.proposal",
        "proposalId": "7b0e3c1a-0b1e-4b62-9d6e-0f0f5f6a1c11", "revision": 0,
        "routineId": "1c9f4a52-6e0b-4e0c-8a43-5b7f0d2c9e21", "routineName": "독서",
        "unitLabel": "분", "proposalType": "down", "path": "immediate",
        "fromTarget": 20, "toTarget": 10, "durationKind": "this_week",
        "startsOn": "2026-12-25", "untilDate": "2026-12-27"
      }''') as WellyProposal;
      expect(proposal.routineName, '독서');
      expect(proposal.proposalType, ProposalType.down);
      expect((proposal.fromTarget, proposal.toTarget), (20, 10));
      expect(proposal.durationKind, DurationKind.thisWeek);
      expect(proposal.untilDate, '2026-12-27');
    });

    test('기간이 계속이면 untilDate가 null이어도 읽는다', () {
      final proposal = parse('''{
        "v": 1, "type": "welly.proposal", "proposalId": "p", "revision": 1,
        "routineId": "r", "routineName": "독서", "unitLabel": "분", "proposalType": "up",
        "path": "raise", "fromTarget": 10, "toTarget": 15, "durationKind": "permanent",
        "startsOn": "2026-12-25", "untilDate": null
      }''') as WellyProposal;
      expect(proposal.untilDate, isNull);
    });

    test('welly.proposal.result, call.closed, error', () {
      final result = parse(
        '{"v":1,"type":"welly.proposal.result","proposalId":"p","status":"withdrawn","adjustmentId":null}',
      ) as WellyProposalResult;
      expect((result.status, result.adjustmentId), (ProposalStatus.withdrawn, null));

      final closed = parse(
        '{"v":1,"type":"call.closed","reason":"no_response","suggestText":true}',
      ) as CallClosed;
      expect((closed.reason, closed.suggestText), (CallCloseReason.noResponse, true));

      final error =
          parse('{"v":1,"type":"error","code":"proposal_stale","message":"x"}') as CallError;
      expect(error.code, 'proposal_stale');
      expect(parse('{"v":1,"type":"call.wrapup"}'), isA<CallWrapup>());
    });
  });

  group('읽을 수 없는 메시지는 버린다', () {
    for (final (name, json) in [
      ('v가 다름', '{"v":2,"type":"call.wrapup"}'),
      ('v가 없음', '{"type":"call.wrapup"}'),
      ('모르는 type', '{"v":1,"type":"welly.dance"}'),
      ('필드가 빠짐', '{"v":1,"type":"welly.sentence","turnId":1,"text":"안녕"}'),
      ('필드 종류가 다름', '{"v":1,"type":"welly.turn.end","turnId":"1"}'),
      ('모르는 값', '{"v":1,"type":"call.closed","reason":"boom","suggestText":false}'),
      ('객체가 아님', '[1,2]'),
    ]) {
      test(name, () => expect(parse(json), isNull));
    }
  });

  test('앱이 보내는 메시지는 v: 1과 명세의 이름으로 만든다', () {
    expect(
      const UserProposalResponse(
        proposalId: 'p',
        revision: 2,
        action: ProposalAction.keep,
      ).toJson(),
      {
        'v': 1,
        'type': 'user.proposal_response',
        'proposalId': 'p',
        'revision': 2,
        'action': 'keep',
      },
    );
    expect(const CallEnd(reason: CallEndReason.switchToText).toJson(), {
      'v': 1,
      'type': 'call.end',
      'reason': 'switch_to_text',
    });
  });
}
