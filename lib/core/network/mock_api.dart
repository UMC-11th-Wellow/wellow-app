import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 서버 API가 나오기 전에 화면을 만들 때 쓰는 가짜 서버. `env/mock.json`으로 실행할 때만 쓴다.
/// 서버에 API가 생기면 여기서 지운다.
http.Client createMockApi() => MockClient((request) async {
  // 불러오는 중 화면도 볼 수 있게 조금 기다린다.
  await Future<void>.delayed(const Duration(milliseconds: 500));
  final path = request.url.path.replaceFirst('/v1', '');
  return switch ((request.method, path)) {
    ('GET', '/routines/catalog') => _response(200, 'OK', '요청에 성공했어요.', {'items': _routineCatalog}),
    _ => _response(404, 'NOT_FOUND', '가짜 응답이 없는 API예요.', null),
  };
});

http.Response _response(int status, String code, String message, Object? result) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({'isSuccess': status < 400, 'code': code, 'message': message, 'result': result}),
      ),
      status,
    );

/// API 명세 2.4.1의 추천 루틴 24개. 앱이 아직 읽지 않는 값(목표량 등)은 넣지 않았다.
final _routineCatalog = [
  for (final MapEntry(key: category, value: routines) in const {
    'body': [
      ('body_walk', '산책'),
      ('body_stretch', '스트레칭'),
      ('body_water', '물 마시기'),
      ('body_supplement', '영양제'),
    ],
    'mind': [
      ('mind_meditation', '명상'),
      ('mind_breath', '호흡'),
      ('mind_journal', '일기 쓰기'),
      ('mind_tea', '차 한 잔'),
    ],
    'sleep': [
      ('sleep_dim_lights', '조명 낮추기'),
      ('sleep_no_phone', '휴대폰 내려놓기'),
      ('sleep_warm_wash', '따뜻하게 씻기'),
      ('sleep_prepare_bed', '잠자리 준비'),
    ],
    'relationship': [
      ('rel_family', '가족 연락'),
      ('rel_friend', '친구 안부'),
      ('rel_thanks', '고마움 전하기'),
      ('rel_compliment', '칭찬 한마디'),
    ],
    'hobby': [
      ('hobby_reading', '책 읽기'),
      ('hobby_music', '음악 듣기'),
      ('hobby_movie', '영화 보기'),
      ('hobby_drawing', '그림 그리기'),
    ],
    'space': [
      ('space_ventilate', '환기'),
      ('space_desk', '책상 정리'),
      ('space_bedding', '침구 정리'),
      ('space_plant', '식물 돌보기'),
    ],
  }.entries)
    for (final (code, name) in routines)
      {'catalogCode': code, 'category': category, 'shortName': name},
];
