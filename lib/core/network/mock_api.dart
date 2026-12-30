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

/// 이름은 Figma F3-02의 추천 루틴 24개다. 서버가 `catalogCode`를 아직 정하지 않아 임시 값을 쓰고,
/// 앱이 아직 읽지 않는 값(목표량 등)은 넣지 않았다.
final _routineCatalog = [
  for (final MapEntry(key: category, value: names) in const {
    'body': ['산책', '스트레칭', '물 마시기', '영양제'],
    'mind': ['명상', '호흡', '일기 쓰기', '차 한 잔'],
    'sleep': ['조명 낮추기', '폰 내려놓기', '따뜻한 샤워', '잠자리 준비'],
    'relationship': ['가족 연락', '친구 안부', '감사 전하기', '칭찬 한마디'],
    'hobby': ['책 읽기', '음악 듣기', '영화 보기', '그림 그리기'],
    'space': ['환기', '책상 정리', '침구 정리', '식물 돌보기'],
  }.entries)
    for (final (index, name) in names.indexed)
      {'catalogCode': 'mock-$category-$index', 'category': category, 'shortName': name},
];
