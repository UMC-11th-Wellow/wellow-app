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
    // 앱이 아직 만든 루틴의 내용을 읽지 않아 비워 둔다.
    ('POST', '/routines') => _response(201, 'CREATED', '루틴을 만들었어요.', null),
    // 앱이 아직 돌려받은 내 정보를 읽지 않아 비워 둔다.
    ('PATCH', '/me') => _response(200, 'OK', '요청에 성공했어요.', null),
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

/// API 명세 2.4.1의 추천 루틴 24개. 앱이 아직 읽지 않는 값(전체 이름, 시간대 등)은 넣지 않았다.
final _routineCatalog = [
  for (final MapEntry(key: category, value: routines) in const {
    'body': [
      ('body_walk', '산책', 'time', 20, '분'),
      ('body_stretch', '스트레칭', 'time', 10, '분'),
      ('body_water', '물 마시기', 'count', 4, '컵'),
      ('body_supplement', '영양제', 'count', 1, '회'),
    ],
    'mind': [
      ('mind_meditation', '명상', 'time', 10, '분'),
      ('mind_breath', '호흡', 'time', 5, '분'),
      ('mind_journal', '일기 쓰기', 'start', 3, '줄'),
      ('mind_tea', '차 한 잔', 'time', 10, '분'),
    ],
    'sleep': [
      ('sleep_dim_lights', '조명 낮추기', 'count', 1, '회'),
      ('sleep_no_phone', '휴대폰 내려놓기', 'time', 30, '분'),
      ('sleep_warm_wash', '따뜻하게 씻기', 'count', 1, '회'),
      ('sleep_prepare_bed', '잠자리 준비', 'count', 1, '회'),
    ],
    'relationship': [
      ('rel_family', '가족 연락', 'count', 1, '회'),
      ('rel_friend', '친구 안부', 'count', 1, '회'),
      ('rel_thanks', '고마움 전하기', 'count', 1, '회'),
      ('rel_compliment', '칭찬 한마디', 'count', 1, '회'),
    ],
    'hobby': [
      ('hobby_reading', '책 읽기', 'time', 20, '분'),
      ('hobby_music', '음악 듣기', 'time', 15, '분'),
      ('hobby_movie', '영화 보기', 'time', 30, '분'),
      ('hobby_drawing', '그림 그리기', 'time', 15, '분'),
    ],
    'space': [
      ('space_ventilate', '환기', 'time', 10, '분'),
      ('space_desk', '책상 정리', 'time', 5, '분'),
      ('space_bedding', '침구 정리', 'count', 1, '회'),
      ('space_plant', '식물 돌보기', 'count', 1, '회'),
    ],
  }.entries)
    for (final (code, name, unit, target, unitLabel) in routines)
      {
        'catalogCode': code,
        'category': category,
        'shortName': name,
        'unit': unit,
        'unitLabel': unitLabel,
        'defaultTarget': target,
      },
];
