import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 서버 API가 나오기 전에 화면을 만들 때 쓰는 가짜 서버. `env/mock.json`으로 실행할 때만 쓴다.
/// 서버에 API가 생기면 여기서 지운다.
http.Client createMockApi() {
  // 앱을 켠 동안에는 고른 결과를 `날짜/루틴 id`별로 기억한다. 처음 값은 오늘 결과로 친다.
  final today = _serviceDate();
  final results = <String, Object?>{
    for (final routine in _myRoutines) '$today/${routine['id']}': routine['todayStatus'],
  };
  return MockClient((request) => _handle(request, results));
}

/// 하루는 새벽 4시에 바뀐다.
String _serviceDate() =>
    DateTime.now().subtract(const Duration(hours: 4)).toIso8601String().substring(0, 10);

Future<http.Response> _handle(http.Request request, Map<String, Object?> results) async {
  // 불러오는 중 화면도 볼 수 있게 조금 기다린다.
  await Future<void>.delayed(const Duration(milliseconds: 500));
  final path = request.url.path.replaceFirst('/v1', '');
  if (RegExp(r'^/checkins/([^/]+)/routines/([^/]+)$').firstMatch(path) case final match?
      when request.method == 'PUT') {
    final id = match[2];
    final body = jsonDecode(request.body);
    if (body is! Map || !_myRoutines.any((item) => item['id'] == id)) {
      return _response(404, 'NOT_FOUND', '찾을 수 없어요.', null);
    }
    results['${match[1]}/$id'] = body['status'];
    return _response(200, 'OK', '요청에 성공했어요.', {'routineId': id, 'status': body['status']});
  }
  final today = _serviceDate();
  return switch ((request.method, path)) {
    ('GET', '/routines') => _response(200, 'OK', '요청에 성공했어요.', {
      'serviceDate': today,
      'items': [
        for (final routine in _myRoutines)
          {...routine, 'todayStatus': results['$today/${routine['id']}']},
      ],
    }),
    ('GET', '/routines/catalog') => _response(200, 'OK', '요청에 성공했어요.', {'items': _routineCatalog}),
    // 앱은 만든 루틴의 id만 읽는다. 오늘의 루틴 목록에는 넣지 않는다.
    ('POST', '/routines') => _response(201, 'CREATED', '루틴을 만들었어요.', {
      'id': 'mock-created-${DateTime.now().microsecondsSinceEpoch}',
    }),
    // 온보딩에서 돌아가 루틴을 고치거나 뺐을 때.
    ('PATCH' || 'DELETE', final path) when path.startsWith('/routines/mock-created-') => _response(
      200,
      'OK',
      '요청에 성공했어요.',
      null,
    ),
    // 앱이 아직 돌려받은 내 정보를 읽지 않아 비워 둔다.
    ('PATCH', '/me') => _response(200, 'OK', '요청에 성공했어요.', null),
    ('GET', '/legal/documents') => _response(200, 'OK', '요청에 성공했어요.', {'items': _legalDocuments}),
    // 앱이 아직 돌려받은 동의 목록을 읽지 않아 비워 둔다.
    ('PUT', '/me/consents') => _response(200, 'CONSENT_SAVE_SUCCESS', '동의를 저장했어요.', null),
    _ => _response(404, 'NOT_FOUND', '가짜 응답이 없는 API예요.', null),
  };
}

http.Response _response(int status, String code, String message, Object? result) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({'isSuccess': status < 400, 'code': code, 'message': message, 'result': result}),
      ),
      status,
    );

/// 개발 서버가 주는 동의 문서. 전문은 짧게 줄였다.
const _legalDocuments = <Map<String, Object?>>[
  {
    'consentType': 'terms',
    'version': '2026-12-29-draft',
    'title': '서비스 이용약관',
    'required': true,
    'content':
        '## 서비스 이용\n\n웰로우는 웰리와의 AI 대화, 루틴 관리와 회고를 제공해요. 소셜 계정으로 로그인해 이용할 수 있어요.\n\n'
        '## 계정 관리\n\n본인의 계정을 사용해 주세요. 다른 사람이 계정을 사용한 것 같다면 고객지원에 알려 주세요.',
  },
  {
    'consentType': 'privacy',
    'version': '2026-12-29-draft',
    'title': '개인정보 수집·이용',
    'required': true,
    'content': '## 어떤 정보를 이용하나요?\n\n로그인 정보는 계정 확인에, 루틴과 실천 기록은 진행 상황을 보여 주는 데 사용해요.',
  },
  {
    'consentType': 'age_19_plus',
    'version': '2026-12-29-draft',
    'title': '만 19세 이상입니다',
    'required': true,
    'content': null,
  },
  {
    'consentType': 'voice_processing',
    'version': '2026-12-29-draft',
    'title': '음성 처리',
    'required': false,
    'content': null,
  },
  {
    'consentType': 'marketing_push',
    'version': '2026-12-29-draft',
    'title': '마케팅 정보 수신',
    'required': false,
    'content': null,
  },
];

/// Figma F3-01에 있는 루틴. 앱이 아직 읽지 않는 값은 넣지 않았다.
const _myRoutines = <Map<String, Object?>>[
  {
    'id': 'mock-stretch',
    'catalogCode': 'body_stretch',
    'name': '스트레칭',
    'category': 'body',
    'unit': 'time',
    'unitLabel': '분',
    'currentTarget': 10,
    'todayGroup': 'today',
    'todayStatus': 'done',
  },
  {
    'id': 'mock-walk',
    'catalogCode': 'body_walk',
    'name': '산책',
    'category': 'body',
    'unit': 'time',
    'unitLabel': '분',
    'currentTarget': 20,
    'todayGroup': 'today',
    'todayStatus': 'partial',
  },
  {
    'id': 'mock-reading',
    'catalogCode': 'hobby_reading',
    'name': '독서',
    'category': 'hobby',
    'unit': 'time',
    'unitLabel': '분',
    'currentTarget': 10,
    'todayGroup': 'today',
    'todayStatus': null,
    'activeAdjustmentLabel': '이번 주만 20분에서 줄였어요',
  },
  {
    'id': 'mock-meditation',
    'catalogCode': 'mind_meditation',
    'name': '명상',
    'category': 'mind',
    'unit': 'time',
    'unitLabel': '분',
    'currentTarget': 5,
    'todayGroup': 'today',
    'todayStatus': null,
  },
  {
    'id': 'mock-journal',
    'catalogCode': 'mind_journal',
    'name': '일기',
    'category': 'mind',
    'unit': 'start',
    'unitLabel': '줄',
    'currentTarget': 1,
    'todayGroup': 'off',
    'todayStatus': null,
  },
];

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
