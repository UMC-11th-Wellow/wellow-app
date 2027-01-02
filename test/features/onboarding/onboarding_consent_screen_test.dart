import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

Map<String, Object?> document(
  String type,
  String title, {
  bool isRequired = true,
  String? content,
  String version = 'v1',
}) => {
  'consentType': type,
  'version': version,
  'title': title,
  'required': isRequired,
  'content': content,
};

List<Map<String, Object?>> documents({String version = 'v1'}) => [
  document('terms', '서비스 이용약관', content: '## 서비스 이용\n\n내용', version: version),
  document('privacy', '개인정보 수집·이용', content: '내용', version: version),
  document('age_19_plus', '만 19세 이상입니다', version: version),
  document('voice_processing', '음성 처리', isRequired: false, version: version),
  document('marketing_push', '마케팅 정보 수신', isRequired: false, version: version),
];

http.Response response(Object? result, {int status = 200, String code = 'OK', String text = ''}) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({'isSuccess': status < 400, 'code': code, 'message': text, 'result': result}),
      ),
      status,
    );

void main() {
  final saves = <http.Request>[];
  final opened = <String>[];
  var doneCount = 0;
  var backCount = 0;

  Future<void> pump(
    WidgetTester tester, {
    Future<http.Response> Function()? load,
    Future<http.Response> Function()? save,
  }) async {
    saves.clear();
    opened.clear();
    doneCount = 0;
    backCount = 0;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(
            ApiClient(
              MockClient((request) {
                if (request.method == 'GET') {
                  return load?.call() ?? Future.value(response({'items': documents()}));
                }
                saves.add(request);
                return save?.call() ?? Future.value(response(null));
              }),
              baseUrl: 'https://test.invalid/v1',
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingConsentScreen(
            onBack: () => backCount++,
            onOpenDocument: opened.add,
            onDone: () => doneCount++,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  bool canSubmit(WidgetTester tester) =>
      tester.widget<WellowButton>(find.byType(WellowButton)).onPressed != null;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pump();
  }

  Finder check(String label) => find.bySemanticsLabel(label);

  const required = ['필수, 만 19세 이상입니다', '필수, 서비스 이용약관', '필수, 개인정보 수집·이용'];
  const marketing = '선택, 마케팅 정보 수신';

  void expectChecked(WidgetTester tester, String label, bool isChecked) => expect(
    tester.getSemantics(check(label)),
    isSemantics(hasCheckedState: true, isChecked: isChecked),
    reason: label,
  );

  Object? savedItems() => (jsonDecode(saves.last.body) as Map<String, Object?>)['items'];

  testWidgets('필수 문서와 마케팅 수신만 Figma 순서로 보여 준다', (tester) async {
    await pump(tester);
    final tops = [
      for (final label in [...required, marketing]) tester.getTopLeft(check(label)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('음성 처리'), findsNothing);
    expect(canSubmit(tester), isFalse);
  });

  testWidgets('모두 동의하면 모두 켜지고, 다시 누르면 모두 꺼진다', (tester) async {
    await pump(tester);
    await tap(tester, find.text('모두 동의하기'));
    for (final label in [...required, marketing]) {
      expectChecked(tester, label, true);
    }
    expect(canSubmit(tester), isTrue);
    expect(find.text('필수만 동의'), findsNothing);
    await tap(tester, find.text('모두 동의하기'));
    for (final label in [...required, marketing]) {
      expectChecked(tester, label, false);
    }
    expect(canSubmit(tester), isFalse);
  });

  testWidgets('필수만 동의하면 선택은 꺼지고, 필수 동의 해제로 푼다', (tester) async {
    await pump(tester);
    await tap(tester, check(marketing));
    await tap(tester, find.text('필수만 동의'));
    for (final label in required) {
      expectChecked(tester, label, true);
    }
    expectChecked(tester, marketing, false);
    expect(canSubmit(tester), isTrue);
    await tap(tester, find.text('필수 동의 해제'));
    expectChecked(tester, required.first, false);
    expect(canSubmit(tester), isFalse);
  });

  testWidgets('필수를 하나라도 빼면 계속할 수 없다', (tester) async {
    await pump(tester);
    for (final label in required.skip(1)) {
      await tap(tester, check(label));
    }
    await tap(tester, check(marketing));
    expect(canSubmit(tester), isFalse);
    await tap(tester, check(required.first));
    expect(canSubmit(tester), isTrue);
  });

  testWidgets('약관 이름을 누르면 전문을 열고 동의는 바뀌지 않는다', (tester) async {
    await pump(tester);
    await tap(tester, find.text('서비스 이용약관'));
    expect(opened, ['terms']);
    expectChecked(tester, '필수, 서비스 이용약관', false);
    // 전문이 없는 문서는 이름을 눌러도 동의가 바뀐다.
    await tap(tester, find.text('만 19세 이상입니다'));
    expect(opened, ['terms']);
    expectChecked(tester, '필수, 만 19세 이상입니다', true);
  });

  testWidgets('보여 준 버전으로 동의 여부를 모두 저장하고 넘어간다', (tester) async {
    await pump(tester);
    await tap(tester, find.text('필수만 동의'));
    await tap(tester, find.text('동의하고 계속하기'));
    await tester.pumpAndSettle();
    expect(saves.single.method, 'PUT');
    expect(saves.single.url.path, '/v1/me/consents');
    expect(savedItems(), [
      {'consentType': 'age_19_plus', 'granted': true, 'documentVersion': 'v1'},
      {'consentType': 'terms', 'granted': true, 'documentVersion': 'v1'},
      {'consentType': 'privacy', 'granted': true, 'documentVersion': 'v1'},
      {'consentType': 'marketing_push', 'granted': false},
    ]);
    expect(doneCount, 1);
  });

  testWidgets('저장하는 동안에는 바꾸거나 돌아가거나 다시 누를 수 없다', (tester) async {
    final saving = Completer<http.Response>();
    await pump(tester, save: () => saving.future);
    await tap(tester, find.text('모두 동의하기'));
    await tester.tap(find.text('동의하고 계속하기'));
    await tester.tap(find.text('동의하고 계속하기'));
    await tester.pump();
    expect(find.text('저장하고 있어요'), findsOneWidget);
    await tester.tap(find.text('모두 동의하기'), warnIfMissed: false);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    expect(backCount, 0);
    expect(saves, hasLength(1));
    saving.complete(response(null));
    await tester.pumpAndSettle();
    expect(doneCount, 1);
  });

  testWidgets('저장하지 못하면 이유를 알리고 고른 동의 그대로 다시 저장할 수 있다', (tester) async {
    var fail = true;
    await pump(tester, save: () async => fail ? throw http.ClientException('끊김') : response(null));
    await tap(tester, find.text('모두 동의하기'));
    await tap(tester, find.text('동의하고 계속하기'));
    await tester.pump();
    expect(find.textContaining('연결이 원활하지 않아요'), findsOneWidget);
    expect(doneCount, 0);
    fail = false;
    expect(canSubmit(tester), isTrue);
    await tap(tester, find.text('동의하고 계속하기'));
    await tester.pumpAndSettle();
    expect(doneCount, 1);
  });

  testWidgets('그사이 문서가 바뀌었으면 새 문서로 다시 동의받는다', (tester) async {
    var version = 'v1';
    await pump(
      tester,
      load: () async => response({'items': documents(version: version)}),
      save: () async => version == 'v2' && !saves.last.body.contains('v2')
          ? response(null, status: 400, code: 'CONSENT_VERSION_NOT_SUPPORTED', text: '문서가 바뀌었어요.')
          : response(null),
    );
    await tap(tester, find.text('모두 동의하기'));
    version = 'v2';
    await tap(tester, find.text('동의하고 계속하기'));
    await tester.pumpAndSettle();
    expect(find.text('문서가 바뀌었어요.'), findsOneWidget);
    expect(doneCount, 0);
    expect(canSubmit(tester), isFalse);
    expectChecked(tester, required.first, false);
    await tap(tester, find.text('모두 동의하기'));
    await tap(tester, find.text('동의하고 계속하기'));
    await tester.pumpAndSettle();
    expect(saves.last.body, contains('v2'));
    expect(doneCount, 1);
  });

  testWidgets('불러오는 중과 불러오기 실패를 보여 주고 다시 불러온다', (tester) async {
    var loading = Completer<http.Response>();
    await pump(tester, load: () => loading.future);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(canSubmit(tester), isFalse);
    loading.completeError(http.ClientException('끊김'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('연결이 원활하지 않아요'), findsOneWidget);
    loading = Completer()..complete(response({'items': documents()}));
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('모두 동의하기'), findsOneWidget);
  });

  testWidgets('필수 문서가 오지 않으면 동의한 것으로 넘기지 않는다', (tester) async {
    await pump(tester, load: () async => response({'items': <Object?>[]}));
    expect(find.text('다시 시도'), findsOneWidget);
    expect(canSubmit(tester), isFalse);
  });

  testWidgets('시트 바깥을 누르면 돌아간다', (tester) async {
    await pump(tester);
    await tester.tapAt(const Offset(10, 10));
    expect(backCount, 1);
  });

  for (final (size, scale) in const [
    (Size(320, 568), 1.0),
    (Size(320, 568), 2.0),
    (Size(840, 1180), 1.0),
    (Size(840, 1180), 2.0),
  ]) {
    testWidgets('${size.width.toInt()}pt, 글자 $scale배에서 잘리지 않고 누를 자리가 44 이상이다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester);
      expect(tester.takeException(), isNull);
      for (final label in [...required, marketing]) {
        await tester.ensureVisible(check(label));
        await tester.pump();
        final target = tester.getSize(check(label));
        expect(target.height, greaterThanOrEqualTo(44), reason: label);
        expect(target.width, greaterThanOrEqualTo(44), reason: label);
      }
      expect(tester.getRect(find.byType(WellowButton)).bottom, lessThanOrEqualTo(size.height - 34));
    });
  }
}
