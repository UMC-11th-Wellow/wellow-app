import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/my/data/my_profile.dart';
import 'package:wellow_app/features/my/data/my_repository.dart';
import 'package:wellow_app/features/my/my.dart';

import 'my_test_app.dart';

class _LoadingRepository implements MyRepository {
  final _never = Completer<MyProfile>();

  @override
  Future<MyProfile> fetchProfile() => _never.future;

  @override
  Future<void> updateCallName(String? callName) async {}
}

/// 처음에는 실패하고, 다시 시도하면 [retry]가 끝날 때까지 기다린다.
class _SlowRetryRepository implements MyRepository {
  final retry = Completer<MyProfile>();
  var calls = 0;

  @override
  Future<MyProfile> fetchProfile() async {
    calls++;
    if (calls == 1) throw const ApiException(ApiException.networkError);
    return retry.future;
  }

  @override
  Future<void> updateCallName(String? callName) async {}
}

class _FailingRepository implements MyRepository {
  var calls = 0;

  @override
  Future<MyProfile> fetchProfile() async {
    calls++;
    if (calls == 1) throw const ApiException(ApiException.networkError);
    return FakeMyRepository.sample;
  }

  @override
  Future<void> updateCallName(String? callName) async {}
}

void main() {
  testWidgets('Figma F7-01처럼 내 정보와 지금 설정 값이 나온다', (tester) async {
    await tester.pumpWidget(myTestApp(FakeMyRepository()));
    await tester.pumpAndSettle();

    expect(find.text('조이'), findsNWidgets(2));
    expect(find.text('플러스 구독 중'), findsOneWidget);
    expect(find.text('다음 결제일  12월 14일'), findsOneWidget);
    expect(find.text('친근한'), findsOneWidget);
    expect(find.text('오후 10:00'), findsOneWidget);
    expect(find.text('4개'), findsOneWidget);
    expect(find.text('연결됨'), findsOneWidget);
    expect(find.text('플러스'), findsOneWidget);
    for (final title in ['나와 웰리', '기록과 연동', '계정', '알림 설정', '메모리 관리', '이용 안내']) {
      expect(find.text(title), findsOneWidget);
    }
    await tester.scrollUntilVisible(find.text('탈퇴하기'), 100);
    expect(find.text('로그아웃'), findsOneWidget);
  });

  testWidgets('무료면 플러스 표시와 다음 결제일이 나오지 않는다', (tester) async {
    final free = MyProfile(
      callName: '조이',
      plan: Plan.free,
      nextBillingDate: null,
      tone: WellyTone.gentle,
      callMinute: 1440,
      souvenirCount: 0,
      isCalendarConnected: false,
    );
    await tester.pumpWidget(myTestApp(FakeMyRepository(profile: free)));
    await tester.pumpAndSettle();

    expect(find.text('플러스 구독 중'), findsNothing);
    expect(find.textContaining('다음 결제일'), findsNothing);
    expect(find.text('플러스'), findsNothing);
    expect(find.text('연결됨'), findsNothing);
    expect(find.text('다정한'), findsOneWidget);
    expect(find.text('오전 12:00'), findsOneWidget);
  });

  testWidgets('불러오는 동안에는 로딩 표시가 나온다', (tester) async {
    await tester.pumpWidget(myTestApp(_LoadingRepository()));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('다시 시도를 누르면 결과가 올 때까지 오류 대신 로딩 표시가 나온다', (tester) async {
    final repository = _SlowRetryRepository();
    await tester.pumpWidget(myTestApp(repository));
    await tester.pump();
    expect(find.text('다시 시도'), findsOneWidget);

    await tester.tap(find.text('다시 시도'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('다시 시도'), findsNothing);

    repository.retry.complete(FakeMyRepository.sample);
    await tester.pumpAndSettle();
    expect(find.text('플러스 구독 중'), findsOneWidget);
  });

  testWidgets('불러오지 못하면 오류 화면이 나오고 다시 시도하면 내 정보가 나온다', (tester) async {
    await tester.pumpWidget(myTestApp(_FailingRepository()));
    await tester.pumpAndSettle();
    expect(find.text('연결이 원활하지 않아요. 인터넷을 확인하고 다시 시도해 주세요.'), findsOneWidget);

    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('플러스 구독 중'), findsOneWidget);
  });

  testWidgets('부르는 이름을 누르면 F7-02로 간다', (tester) async {
    await tester.pumpWidget(myTestApp(FakeMyRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('부르는 이름'));
    await tester.pumpAndSettle();
    expect(find.byType(CallNameScreen), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(840, 700)]) {
    testWidgets('글자를 2배로 키워도 ${size.width.toInt()}pt 화면에서 잘리지 않는다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(myTestApp(FakeMyRepository()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
