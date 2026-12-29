/// 통화 중 LiveKit 데이터 메시지(topic `wellow`)로 주고받는 JSON. API 명세 3.2절.
///
/// 모든 메시지는 `v: 1`과 `type`을 가진다. 모양이 바뀌면 서버가 `v`를 올리므로,
/// 모르는 `v`나 `type`, 필드가 빠진 메시지는 버린다(null).
library;

/// 서버(웰리)가 앱에 보내는 메시지.
sealed class CallMessage {
  const CallMessage();

  static const version = 1;

  static CallMessage? fromJson(Object? json) {
    if (json is! Map<String, Object?> || json['v'] != version) return null;
    return switch (json) {
      {
        'type': 'call.ready',
        'callId': final String callId,
        'remainingSec': final int remainingSec,
        'wrapupInSec': final int wrapupInSec,
        'tone': final String tone,
      } =>
        CallReady(callId: callId, remainingSec: remainingSec, wrapupInSec: wrapupInSec, tone: tone),
      {'type': 'user.speech', 'turnId': final int turnId, 'state': final String state} =>
        switch (state) {
          'started' => UserSpeech(turnId: turnId, isSpeaking: true),
          'stopped' => UserSpeech(turnId: turnId, isSpeaking: false),
          _ => null,
        },
      {
        'type': 'user.transcript',
        'turnId': final int turnId,
        'text': final String text,
        'final': final bool isFinal,
      } =>
        UserTranscript(turnId: turnId, text: text, isFinal: isFinal),
      {
        'type': 'welly.sentence',
        'turnId': final int turnId,
        'sentenceId': final int sentenceId,
        'text': final String text,
      } =>
        WellySentence(turnId: turnId, sentenceId: sentenceId, text: text),
      {'type': 'welly.turn.end', 'turnId': final int turnId} => WellyTurnEnd(turnId: turnId),
      {'type': 'welly.stopped', 'turnId': final int turnId, 'reason': final String reason} =>
        switch (WellyStopReason.fromWire(reason)) {
          final reason? => WellyStopped(turnId: turnId, reason: reason),
          null => null,
        },
      {'type': 'call.wrapup'} => const CallWrapup(),
      {'type': 'welly.proposal'} => WellyProposal.fromJson(json),
      {
        'type': 'welly.proposal.result',
        'proposalId': final String proposalId,
        'status': final String status,
        'adjustmentId': final String? adjustmentId,
      } =>
        switch (ProposalStatus.fromWire(status)) {
          final status? => WellyProposalResult(
            proposalId: proposalId,
            status: status,
            adjustmentId: adjustmentId,
          ),
          null => null,
        },
      {
        'type': 'call.closed',
        'reason': final String reason,
        'suggestText': final bool suggestText,
      } =>
        switch (CallCloseReason.fromWire(reason)) {
          final reason? => CallClosed(reason: reason, suggestText: suggestText),
          null => null,
        },
      {'type': 'error', 'code': final String code, 'message': final String message} => CallError(
        code: code,
        message: message,
      ),
      _ => null,
    };
  }
}

/// 통화 시작 또는 다시 붙음. 시계는 [remainingSec]으로 맞춘다.
class CallReady extends CallMessage {
  const CallReady({
    required this.callId,
    required this.remainingSec,
    required this.wrapupInSec,
    required this.tone,
  });

  final String callId;
  final int remainingSec;

  /// 마무리까지 남은 시간. 이미 지났으면 0.
  final int wrapupInSec;

  /// 이번 통화의 웰리 말투. 값의 종류는 서버 명세가 정해지면 enum으로 바꾼다.
  final String tone;
}

/// 사용자가 말하기 시작함·멈춤(화면 표시용).
class UserSpeech extends CallMessage {
  const UserSpeech({required this.turnId, required this.isSpeaking});

  final int turnId;
  final bool isSpeaking;
}

/// 사용자 말 자막. [text]는 그 차례에서 지금까지 받아쓴 전체다.
/// 웰리 대답보다 늦게 올 수 있으므로 [turnId] 순서로 놓는다.
class UserTranscript extends CallMessage {
  const UserTranscript({required this.turnId, required this.text, required this.isFinal});

  final int turnId;
  final String text;
  final bool isFinal;
}

/// 웰리 문장(자막). 그 문장의 음성이 나가기 시작할 때 온다.
class WellySentence extends CallMessage {
  const WellySentence({required this.turnId, required this.sentenceId, required this.text});

  final int turnId;
  final int sentenceId;
  final String text;
}

class WellyTurnEnd extends CallMessage {
  const WellyTurnEnd({required this.turnId});

  final int turnId;
}

enum WellyStopReason {
  /// 사용자가 끼어듦.
  bargeIn('barge_in'),

  /// 사용자가 말을 이어 가 답을 다시 만듦.
  replaced('replaced');

  const WellyStopReason(this.wire);

  final String wire;

  static WellyStopReason? fromWire(String wire) =>
      values.where((reason) => reason.wire == wire).firstOrNull;
}

/// 웰리가 답을 멈춤. 음성은 서버가 멈춘다.
class WellyStopped extends CallMessage {
  const WellyStopped({required this.turnId, required this.reason});

  final int turnId;
  final WellyStopReason reason;
}

/// 마무리 시작.
class CallWrapup extends CallMessage {
  const CallWrapup();
}

enum ProposalType { down, up }

/// 제안 기간. API 명세 2.8절.
enum DurationKind {
  tomorrowOnly('tomorrow_only'),
  thisWeek('this_week'),
  customDate('custom_date'),
  permanent('permanent');

  const DurationKind(this.wire);

  final String wire;

  static DurationKind? fromWire(String wire) =>
      values.where((kind) => kind.wire == wire).firstOrNull;
}

/// 통화 중 제안 카드(F4-05, F4-05a). API 명세 3.4절.
/// 같은 [proposalId]로 [revision]이 올라간 카드가 다시 오면 그것으로 바꿔 보여 준다.
class WellyProposal extends CallMessage {
  const WellyProposal({
    required this.proposalId,
    required this.revision,
    required this.routineId,
    required this.routineName,
    required this.unitLabel,
    required this.proposalType,
    required this.path,
    required this.fromTarget,
    required this.toTarget,
    required this.durationKind,
    required this.startsOn,
    required this.untilDate,
  });

  final String proposalId;
  final int revision;
  final String routineId;
  final String routineName;

  /// `분`, `회`처럼 목표량 뒤에 붙는 말.
  final String unitLabel;
  final ProposalType proposalType;

  /// 제안이 나온 이유(`immediate` 등). 문구는 앱이 만든다.
  final String path;
  final num fromTarget;
  final num toTarget;
  final DurationKind durationKind;

  /// `2026-12-25`처럼 날짜만 있는 값. 시간대 없이 그날을 뜻한다.
  final String startsOn;

  /// 기간이 [DurationKind.permanent]면 없다.
  final String? untilDate;

  static WellyProposal? fromJson(Map<String, Object?> json) => switch (json) {
    {
      'proposalId': final String proposalId,
      'revision': final int revision,
      'routineId': final String routineId,
      'routineName': final String routineName,
      'unitLabel': final String unitLabel,
      'proposalType': final String proposalType,
      'path': final String path,
      'fromTarget': final num fromTarget,
      'toTarget': final num toTarget,
      'durationKind': final String durationKind,
      'startsOn': final String startsOn,
    } =>
      switch ((
        ProposalType.values.asNameMap()[proposalType],
        DurationKind.fromWire(durationKind),
        json['untilDate'],
      )) {
        (final type?, final duration?, final String? untilDate) => WellyProposal(
          proposalId: proposalId,
          revision: revision,
          routineId: routineId,
          routineName: routineName,
          unitLabel: unitLabel,
          proposalType: type,
          path: path,
          fromTarget: fromTarget,
          toTarget: toTarget,
          durationKind: duration,
          startsOn: startsOn,
          untilDate: untilDate,
        ),
        _ => null,
      },
    _ => null,
  };
}

enum ProposalStatus {
  accepted,
  rejected,

  /// 위기 발화로 카드를 거둠. 거절이 아니다.
  withdrawn;

  static ProposalStatus? fromWire(String wire) => values.asNameMap()[wire];
}

class WellyProposalResult extends CallMessage {
  const WellyProposalResult({
    required this.proposalId,
    required this.status,
    required this.adjustmentId,
  });

  final String proposalId;
  final ProposalStatus status;
  final String? adjustmentId;
}

enum CallCloseReason {
  completed('completed'),
  limit('limit'),
  noResponse('no_response'),
  userHangup('user_hangup'),
  switchToText('switch_to_text'),
  error('error');

  const CallCloseReason(this.wire);

  final String wire;

  static CallCloseReason? fromWire(String wire) =>
      values.where((reason) => reason.wire == wire).firstOrNull;
}

/// 통화 끝. [suggestText]면 텍스트 회고로 이어 간다.
class CallClosed extends CallMessage {
  const CallClosed({required this.reason, required this.suggestText});

  final CallCloseReason reason;
  final bool suggestText;
}

/// `bad_message`, `proposal_not_found`, `proposal_stale`, `internal`.
/// [message]는 개발용이라 화면에 그대로 보여 주지 않는다.
class CallError extends CallMessage {
  const CallError({required this.code, required this.message});

  final String code;
  final String message;
}

/// 앱이 서버에 보내는 메시지.
sealed class CallClientMessage {
  const CallClientMessage();

  Map<String, Object?> toJson();
}

enum ProposalAction {
  /// 좋아요.
  accept,

  /// 그대로 할게요.
  keep,
}

/// 제안 카드에 답함. 버튼을 눌러야만 보낸다(말로 "좋아"라고 해도 적용하지 않는다).
class UserProposalResponse extends CallClientMessage {
  const UserProposalResponse({
    required this.proposalId,
    required this.revision,
    required this.action,
  });

  final String proposalId;
  final int revision;
  final ProposalAction action;

  @override
  Map<String, Object?> toJson() => {
    'v': CallMessage.version,
    'type': 'user.proposal_response',
    'proposalId': proposalId,
    'revision': revision,
    'action': action.name,
  };
}

enum CallEndReason {
  userHangup('user_hangup'),
  switchToText('switch_to_text');

  const CallEndReason(this.wire);

  final String wire;
}

class CallEnd extends CallClientMessage {
  const CallEnd({required this.reason});

  final CallEndReason reason;

  @override
  Map<String, Object?> toJson() => {
    'v': CallMessage.version,
    'type': 'call.end',
    'reason': reason.wire,
  };
}
