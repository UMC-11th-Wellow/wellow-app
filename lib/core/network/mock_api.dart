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

/// 이름은 Figma F3-02의 추천 루틴 24개다. 서버가 `catalogCode`와 기본 목표를 아직 정하지 않아 임시 값을
/// 쓴다. 명상(10분)과 물 마시기(1잔)의 목표만 Figma에 있는 값이다.
final _routineCatalog = [
  for (final MapEntry(key: category, value: routines) in const {
    'body': [
      ('산책', 'time', 10, '분'),
      ('스트레칭', 'time', 10, '분'),
      ('물 마시기', 'amount', 1, '잔'),
      ('영양제', 'check', 1, null),
    ],
    'mind': [
      ('명상', 'time', 10, '분'),
      ('호흡', 'time', 5, '분'),
      ('일기 쓰기', 'amount', 1, '줄'),
      ('차 한 잔', 'amount', 1, '잔'),
    ],
    'sleep': [
      ('조명 낮추기', 'check', 1, null),
      ('폰 내려놓기', 'check', 1, null),
      ('따뜻한 샤워', 'check', 1, null),
      ('잠자리 준비', 'check', 1, null),
    ],
    'relationship': [
      ('가족 연락', 'count', 1, '회'),
      ('친구 안부', 'count', 1, '회'),
      ('감사 전하기', 'count', 1, '회'),
      ('칭찬 한마디', 'count', 1, '회'),
    ],
    'hobby': [
      ('책 읽기', 'time', 10, '분'),
      ('음악 듣기', 'time', 10, '분'),
      ('영화 보기', 'amount', 1, '편'),
      ('그림 그리기', 'time', 10, '분'),
    ],
    'space': [
      ('환기', 'count', 1, '회'),
      ('책상 정리', 'check', 1, null),
      ('침구 정리', 'check', 1, null),
      ('식물 돌보기', 'check', 1, null),
    ],
  }.entries)
    for (final (index, (name, unit, target, unitLabel)) in routines.indexed)
      {
        'catalogCode': 'mock-$category-$index',
        'category': category,
        'shortName': name,
        'unit': unit,
        'unitLabel': unitLabel,
        'defaultTarget': target,
      },
];
