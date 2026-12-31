import 'package:wellow_app/features/call/data/call_message.dart';

/// 통화 방과 앱 사이의 연결 상태. LiveKit SDK가 잠깐 끊긴 연결을 저절로 다시 붙인다.
enum CallLinkState {
  connected,

  /// 잠깐 끊겨 다시 붙는 중. 통화 시간은 계속 간다.
  reconnecting,

  /// 방에서 나가짐. `call.closed` 없이 이렇게 되면 끊긴 통화다(F4-08).
  disconnected,
}

/// 통화 방 하나와의 연결. 실제 구현은 LiveKit(`livekit_client`)으로 만들 예정이고,
/// 그전까지와 테스트에서는 [FakeCallConnection]을 쓴다. API 명세 3장.
abstract interface class CallConnection {
  /// 웰리(서버)가 보낸 메시지. 방에 들어가기 전에 들어야 첫 메시지를 놓치지 않는다.
  /// 참가자 `welly`가 보낸 것만 흘려보내고, 다른 참가자가 보낸 것은 버린다(API 명세 3.2절).
  Stream<CallMessage> get messages;

  Stream<CallLinkState> get linkStates;

  /// `POST /v1/calls`에서 받은 주소와 토큰(60초)으로 방에 들어가 마이크를 켠다.
  Future<void> connect({required String url, required String token});

  void send(CallClientMessage message);

  /// 음소거해도 통화 시간은 계속 간다. 서버는 이 상태를 LiveKit에서 받는다.
  Future<void> setMicrophoneMuted({required bool isMuted});

  Future<void> disconnect();
}
