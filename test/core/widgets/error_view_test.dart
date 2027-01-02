import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';

void main() {
  Future<void> pump(WidgetTester tester, Object error, {VoidCallback? onRetry}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ErrorView(error: error, onRetry: onRetry ?? () {}),
          ),
        ),
      );

  testWidgets('서버가 보낸 문구를 보여 준다', (tester) async {
    await pump(tester, const ApiException('NOT_FOUND', status: 404, message: '찾을 수 없어요.'));
    expect(find.text('찾을 수 없어요.'), findsOneWidget);
  });

  testWidgets('연결 오류는 웰리와 함께 인터넷 연결을 확인하라고 안내한다', (tester) async {
    await pump(tester, const ApiException(ApiException.networkError));
    expect(find.text('인터넷 연결을 확인해 주세요'), findsOneWidget);
    expect(find.text('Wi-Fi나 모바일 데이터에 연결한 뒤\n다시 시도해 주세요.'), findsOneWidget);
    expect(find.byType(WellyCharacter), findsOneWidget);
  });

  testWidgets('연결 오류가 아니면 인터넷 안내를 보여 주지 않는다', (tester) async {
    await pump(tester, const ApiException('INTERNAL_ERROR', status: 500, message: '서버 문제예요.'));
    expect(find.text('서버 문제예요.'), findsOneWidget);
    expect(find.text('인터넷 연결을 확인해 주세요'), findsNothing);
  });

  testWidgets('화면 일부에 쓰는 모양은 스크롤 안에서도 연결 오류를 작게 보여 준다', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ErrorView.inline(
              error: const ApiException(ApiException.networkError),
              onRetry: () => retried++,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('인터넷을 확인'), findsOneWidget);
    expect(find.byType(WellyCharacter), findsNothing);
    await tester.tap(find.text('다시 시도'));
    expect(retried, 1);
  });

  testWidgets('VoiceOver가 연결 오류 제목을 제목으로 읽는다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, const ApiException(ApiException.networkError));
    expect(
      tester.getSemantics(find.text('인터넷 연결을 확인해 주세요')),
      isSemantics(label: '인터넷 연결을 확인해 주세요', isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('예상 못 한 오류의 내용은 화면에 드러내지 않는다', (tester) async {
    await pump(tester, StateError('secret'));
    expect(find.textContaining('secret'), findsNothing);
    expect(find.textContaining('문제가 생겼어요'), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(840, 700)]) {
    testWidgets('${size.width.toInt()}pt 화면에서 글자를 2배로 키워도 다시 시도를 누를 수 있다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      var retried = 0;
      await pump(tester, const ApiException(ApiException.networkError), onRetry: () => retried++);
      await tester.tap(find.text('다시 시도'));

      expect(retried, 1);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    });
  }
}
