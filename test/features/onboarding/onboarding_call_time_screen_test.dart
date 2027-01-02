import 'dart:async';
import 'dart:convert';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/widgets/wellow_time_picker.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

void main() {
  final requests = <http.Request>[];
  var doneCount = 0;
  var backCount = 0;

  http.Response success() =>
      http.Response('{"isSuccess":true,"code":"OK","message":"","result":null}', 200);

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    Future<http.Response> Function()? respond,
    String? name,
    TimeOfDay? time,
  }) async {
    requests.clear();
    doneCount = 0;
    backCount = 0;
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(
          ApiClient(
            MockClient((request) {
              requests.add(request);
              return respond?.call() ?? Future.value(success());
            }),
            baseUrl: 'https://test.invalid/v1',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    if (name != null) container.read(onboardingNameProvider.notifier).save(name);
    if (time != null) container.read(onboardingCallTimeProvider.notifier).set(time);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingCallTimeScreen(onBack: () => backCount++, onDone: () => doneCount++),
        ),
      ),
    );
    await tester.pump();
    return container;
  }

  void setView(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// 시 바퀴를 한 줄 올린다.
  Future<void> dragHour(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(WellowTimePicker));
    await tester.pumpAndSettle();
    await tester.dragFrom(tester.getCenter(find.byType(WellowTimePicker)), const Offset(0, -50));
  }

  testWidgets('처음에는 오후 10:00이고, 이름과 함께 저장한 뒤 넘어간다', (tester) async {
    final container = await pump(tester, name: '채린');
    expect(container.read(onboardingCallTimeProvider), const TimeOfDay(hour: 22, minute: 0));
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(requests.single.method, 'PATCH');
    expect(requests.single.url.path, '/v1/me');
    expect(jsonDecode(requests.single.body), {
      'callName': '채린',
      'callMinute': 1320,
      'completeOnboarding': true,
    });
    expect(doneCount, 1);
  });

  testWidgets('이름을 건너뛰었으면 이름을 보내지 않는다', (tester) async {
    await pump(tester);
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(jsonDecode(requests.single.body), {'callMinute': 1320, 'completeOnboarding': true});
  });

  testWidgets('바퀴를 돌려 고른 시각을 저장한다', (tester) async {
    await pump(tester);
    await dragHour(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(jsonDecode(requests.single.body), containsPair('callMinute', 1380));
  });

  testWidgets('자정은 1440으로 보낸다', (tester) async {
    await pump(tester, time: const TimeOfDay(hour: 0, minute: 0));
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(jsonDecode(requests.single.body), containsPair('callMinute', 1440));
  });

  testWidgets('저장하는 동안에는 다시 누르거나 돌아가거나 시각을 바꿀 수 없다', (tester) async {
    final response = Completer<http.Response>();
    final container = await pump(tester, respond: () => response.future);
    await tester.tap(find.text('다음'));
    await tester.tap(find.text('다음'));
    await tester.pump();
    expect(find.text('저장하고 있어요'), findsOneWidget);
    await tester.tap(find.text('저장하고 있어요'));
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await dragHour(tester);
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(backCount, 0);
    expect(doneCount, 0);
    expect(container.read(onboardingCallTimeProvider), const TimeOfDay(hour: 22, minute: 0));

    response.complete(success());
    await tester.pumpAndSettle();
    expect(doneCount, 1);
  });

  testWidgets('저장을 누른 바로 뒤에 바퀴가 멈춰도 보낸 시각이 바뀌지 않는다', (tester) async {
    final container = await pump(tester);
    final picker = tester.widget<WellowTimePicker>(find.byType(WellowTimePicker));
    await tester.tap(find.text('다음'));
    // 저장 중 모양으로 다시 그리기 전에 바퀴가 멈춘 경우다.
    picker.onChanged(const TimeOfDay(hour: 23, minute: 0));
    expect(container.read(onboardingCallTimeProvider), const TimeOfDay(hour: 22, minute: 0));
    await tester.pumpAndSettle();
    expect(jsonDecode(requests.single.body), containsPair('callMinute', 1320));
  });

  testWidgets('저장하지 못하면 이유를 알리고, 고른 시각 그대로 다시 저장할 수 있다', (tester) async {
    var fail = true;
    await pump(
      tester,
      time: const TimeOfDay(hour: 7, minute: 30),
      respond: () async => fail ? throw http.ClientException('끊김') : success(),
    );
    await tester.tap(find.text('다음'));
    await tester.pump();
    await tester.pump();
    expect(find.text('연결이 원활하지 않아요. 인터넷을 확인하고 다시 시도해 주세요.'), findsOneWidget);
    expect(doneCount, 0);

    fail = false;
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(2));
    expect(jsonDecode(requests.last.body), containsPair('callMinute', 450));
    expect(doneCount, 1);
  });

  testWidgets('저장하지 않을 때는 뒤로 갈 수 있다', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    expect(backCount, 1);
  });

  testWidgets('VoiceOver로 시를 바꿀 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    final container = await pump(tester);
    final hour = find.semantics.byPredicate((node) => node.value == '10');
    tester.semantics.performAction(hour, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(container.read(onboardingCallTimeProvider), const TimeOfDay(hour: 23, minute: 0));
    handle.dispose();
  });

  for (final (size, scale) in const [
    (Size(320, 568), 1.0),
    (Size(320, 568), 2.0),
    (Size(840, 1180), 1.0),
    (Size(840, 1180), 2.0),
  ]) {
    testWidgets('${size.width.toInt()}pt, 글자 $scale배에서 잘리지 않는다', (tester) async {
      setView(tester, size, textScale: scale);
      await pump(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('매일 이 시간에 웰리가 전화해요.'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('매일 이 시간에 웰리가 전화해요.')).bottom,
        lessThanOrEqualTo(tester.getRect(find.text('다음')).top),
      );
    });
  }
}
