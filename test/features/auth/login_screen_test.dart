import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_theme.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/auth_token_store.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/features/auth/auth.dart';
import 'package:wellow_app/features/auth/data/social_sign_in.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_name_notifier.dart';

class _FakeSignIn implements SocialSignIn {
  Exception? error;
  Completer<void>? gate;
  final calls = <SocialProvider>[];

  @override
  Future<Map<String, Object?>> signIn(SocialProvider provider) async {
    calls.add(provider);
    await gate?.future;
    if (error case final error?) throw error;
    return {'provider': provider.name, 'accessToken': 'social'};
  }
}

http.Response _respond(int status, String code, String message, [Object? result]) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({'isSuccess': status < 400, 'code': code, 'message': message, 'result': result}),
      ),
      status,
    );

http.Response _loggedIn({String? completedAt, String? name}) =>
    _respond(200, 'AUTH_LOGIN_SUCCESS', '로그인했어요.', {
      'accessToken': 'access',
      'refreshToken': 'refresh',
      'isNewUser': true,
      'requiresConsents': true,
      'suggestedCallName': name,
      'user': {'id': 'user', 'onboardingCompletedAt': completedAt},
    });

void main() {
  late _FakeSignIn signIn;
  late MockClientHandler handler;
  late ProviderContainer container;
  late List<LoginResult> results;
  late List<Object?> bodies;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    signIn = _FakeSignIn();
    handler = (_) async => _loggedIn();
    results = [];
    bodies = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(360, 760),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    container = ProviderContainer(
      overrides: [
        socialSignInProvider.overrideWithValue(signIn),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(
            MockClient((request) {
              bodies.add(jsonDecode(request.body));
              return handler(request);
            }),
            baseUrl: 'https://example.com/v1',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: wellowTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LoginScreen(onDone: results.add),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('고른 제공자로 로그인하면 토큰을 저장하고 결과를 알린다', (tester) async {
    await pump(tester);
    for (final (label, provider) in [
      ('카카오로 시작하기', SocialProvider.kakao),
      ('Apple로 시작하기', SocialProvider.apple),
      ('Google로 시작하기', SocialProvider.google),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(signIn.calls.last, provider);
      expect(bodies.last, {'provider': provider.name, 'accessToken': 'social'});
    }
    expect(results, hasLength(3));
    expect(results.last.requiresConsents, isTrue);
    expect(results.last.isOnboarded, isFalse);
    expect((await container.read(authTokenStoreProvider).read())?.accessToken, 'access');
  });

  testWidgets('온보딩을 마친 계정인지 알려 준다', (tester) async {
    handler = (_) async => _loggedIn(completedAt: '2027-01-01T00:00:00.000Z');
    await pump(tester);
    await tester.tap(find.text('카카오로 시작하기'));
    await tester.pumpAndSettle();
    expect(results.single.isOnboarded, isTrue);
  });

  testWidgets('로그인하는 동안에는 다른 버튼도 누를 수 없다', (tester) async {
    signIn.gate = Completer();
    await pump(tester);
    await tester.tap(find.text('카카오로 시작하기'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Apple로 시작하기'));
    await tester.tap(find.text('카카오로 시작하기'));
    await tester.pump();
    expect(signIn.calls, [SocialProvider.kakao]);
    signIn.gate?.complete();
    await tester.pumpAndSettle();
    expect(results, hasLength(1));
  });

  testWidgets('취소하면 안내하고, 다시 누르면 안내가 사라지고 로그인된다', (tester) async {
    signIn.error = const SocialSignInException(isCancelled: true);
    await pump(tester);
    await tester.tap(find.text('카카오로 시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('로그인을 취소했어요.'), findsOneWidget);
    expect(bodies, isEmpty);

    signIn.error = null;
    await tester.tap(find.text('카카오로 시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('로그인을 취소했어요.'), findsNothing);
    expect(results, hasLength(1));
  });

  testWidgets('실패한 이유에 맞게 안내하고 토큰은 저장하지 않는다', (tester) async {
    await pump(tester);
    Future<void> expectNotice(String message) async {
      await tester.tap(find.text('Google로 시작하기'));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
    }

    handler = (_) async => _respond(401, 'AUTH_INVALID_SOCIAL_TOKEN', '서버 문구');
    await expectNotice('로그인하지 못했어요. 다시 시도해 주세요.');
    handler = (_) async => _respond(200, 'AUTH_LOGIN_SUCCESS', '', {'accessToken': 'a'});
    await expectNotice('로그인하지 못했어요. 다시 시도해 주세요.');
    handler = (_) async => _respond(403, 'ACCOUNT_DELETING', '탈퇴를 처리하고 있는 계정이에요.');
    await expectNotice('탈퇴를 처리하고 있는 계정이에요.');
    handler = (_) async => throw http.ClientException('offline');
    await expectNotice('연결이 원활하지 않아요. 인터넷을 확인하고 다시 시도해 주세요.');
    signIn.error = const SocialSignInException();
    await expectNotice('로그인하지 못했어요. 다시 시도해 주세요.');

    expect(results, isEmpty);
    expect(await container.read(authTokenStoreProvider).read(), isNull);
  });

  testWidgets('이름 입력을 건너뛰면 소셜 계정 이름을 쓴다', (tester) async {
    handler = (_) async => _loggedIn(name: '웰리');
    await pump(tester);
    await tester.tap(find.text('카카오로 시작하기'));
    await tester.pumpAndSettle();
    container.read(onboardingNameProvider.notifier).skip();
    expect(container.read(onboardingNameProvider), '웰리');
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(360, 760), 2.0),
    (const Size(840, 700), 1.0),
  ]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()}, 글자 $scale배에서 넘치지 않는다', (
      tester,
    ) async {
      signIn.error = const SocialSignInException();
      await pump(tester, size: size, textScale: scale);
      await tester.tap(find.text('카카오로 시작하기'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Google로 시작하기').hitTestable(), findsOneWidget);
      // 안내가 길어도 첫 줄이 화면 위로 밀려나지 않는다.
      final notice = tester.getRect(find.text('로그인하지 못했어요. 다시 시도해 주세요.'));
      expect(notice.top, greaterThanOrEqualTo(0));
      expect(notice.top, lessThan(tester.getRect(find.byType(WellowBottomAction)).top));
    });
  }

  for (final size in const [Size(320, 568), Size(360, 760), Size(412, 915)]) {
    testWidgets('${size.height.toInt()}pt 높이에서 안내가 버튼 바로 위에 흐려지지 않고 나온다', (tester) async {
      signIn.error = const SocialSignInException();
      await pump(tester, size: size);
      await tester.tap(find.text('카카오로 시작하기'));
      await tester.pumpAndSettle();
      final notice = tester.getRect(
        find.ancestor(of: find.textContaining('로그인하지 못했어요'), matching: find.byType(Container)),
      );
      // 버튼 위의 흰 그라데이션과 딱 붙는다.
      expect(notice.bottom, tester.getRect(find.byKey(WellowBottomAction.fadeKey)).top);
    });
  }

  testWidgets('VoiceOver가 버튼과 제목을 알맞게 읽는다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    for (final label in ['카카오로 시작하기', 'Apple로 시작하기', 'Google로 시작하기']) {
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(label: label, isButton: true, isEnabled: true, hasTapAction: true),
      );
    }
    expect(tester.getSemantics(find.textContaining('나를 알아갈수록')), isSemantics(isHeader: true));
    semantics.dispose();
  });
}
