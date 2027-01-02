import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/features/legal/legal.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    String type = 'terms',
    String version = '2026-12-29-draft',
    String? content = '## 서비스 이용\n\n웰리와 대화해요.\n\n## 계정 관리\n\n본인의 계정을 사용해 주세요.',
    bool fail = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(
            ApiClient(
              MockClient((_) async {
                if (fail) throw http.ClientException('끊김');
                return http.Response.bytes(
                  utf8.encode(
                    jsonEncode({
                      'isSuccess': true,
                      'code': 'OK',
                      'message': '',
                      'result': {
                        'items': [
                          {
                            'consentType': 'terms',
                            'version': version,
                            'title': '서비스 이용약관',
                            'required': true,
                            'content': content,
                          },
                        ],
                      },
                    }),
                  ),
                  200,
                );
              }),
              baseUrl: 'https://test.invalid/v1',
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LegalDocumentScreen(type: type, onBack: () {}),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('제목과 문단을 나눠 보여 주고, 확정 전 문서는 초안이라고 알린다', (tester) async {
    await pump(tester);
    expect(find.text('서비스 이용약관'), findsOneWidget);
    expect(find.text('검토용 초안'), findsOneWidget);
    expect(find.text('서비스 이용'), findsOneWidget);
    expect(find.text('본인의 계정을 사용해 주세요.'), findsOneWidget);
    expect(tester.getSemantics(find.text('계정 관리')), isSemantics(isHeader: true));
  });

  testWidgets('확정한 문서에는 초안 표시가 없다', (tester) async {
    await pump(tester, version: '2027-02-01');
    expect(find.text('서비스 이용약관'), findsOneWidget);
    expect(find.text('검토용 초안'), findsNothing);
  });

  testWidgets('불러오지 못하면 다시 시도할 수 있다', (tester) async {
    await pump(tester, fail: true);
    expect(find.text('다시 시도'), findsOneWidget);
  });

  testWidgets('없는 문서나 전문이 없는 문서는 오류로 알린다', (tester) async {
    await pump(tester, type: 'unknown');
    expect(find.text('다시 시도'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pump(tester, content: null);
    expect(find.text('다시 시도'), findsOneWidget);
  });

  testWidgets('320pt, 글자 2배에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester);
    await tester.ensureVisible(find.text('본인의 계정을 사용해 주세요.'));
    expect(tester.takeException(), isNull);
  });
}
