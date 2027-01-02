import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_setting_row.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

const meditation = CatalogRoutine(
  code: 'mind_meditation',
  category: RoutineCategory.mind,
  name: '명상',
  goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
);
const diary = CatalogRoutine(
  code: 'mind_journal',
  category: RoutineCategory.mind,
  name: '일기 쓰기',
  goal: RoutineGoal(unit: RoutineUnit.start, target: 3, unitLabel: '줄'),
);
const checkOnly = CatalogRoutine(
  code: 'check',
  category: RoutineCategory.mind,
  name: '체크하기',
  goal: RoutineGoal(unit: RoutineUnit.check, target: 1),
);

void main() {
  Future<void> pump(
    WidgetTester tester, {
    CatalogRoutine? catalog,
    String? custom,
    Future<http.Response> Function()? respond,
    VoidCallback? onBack,
    VoidCallback? onDone,
  }) async {
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(
          ApiClient(
            MockClient((_) => respond?.call() ?? Future.value(http.Response('', 500))),
            baseUrl: 'https://test.invalid/v1',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(onboardingCategoriesProvider.notifier).toggle(RoutineCategory.mind);
    final routines = container.read(onboardingRoutinesProvider.notifier);
    if (catalog != null) routines.toggle(catalog);
    if (custom != null) routines.addCustom(custom);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingRoutineSettingScreen(
            index: 0,
            onBack: onBack ?? () {},
            onNext: () {},
            onDone: onDone ?? () {},
          ),
        ),
      ),
    );
    await tester.pump();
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  String valueOf(WidgetTester tester, String title) =>
      tester.widget<WellowSettingRow>(find.widgetWithText(WellowSettingRow, title)).value;

  bool isEnabled(WidgetTester tester, String label) =>
      tester.widget<WellowButton>(find.widgetWithText(WellowButton, label)).onPressed != null;

  Future<void> pickMorning(WidgetTester tester) async {
    await tap(tester, find.text('시간대'));
    await tap(tester, find.text('아침'));
    await tap(tester, find.text('확인'));
  }

  testWidgets('시간대를 고르기 전에는 다음을 누를 수 없다', (tester) async {
    await pump(tester, catalog: meditation);
    expect(find.text('명상은 언제, 얼마나 할까요?', findRichText: true), findsOneWidget);
    expect(valueOf(tester, '하루 목표'), '10분');
    expect(valueOf(tester, '시간대'), '선택');
    expect(valueOf(tester, '반복 요일'), '매일');
    expect(isEnabled(tester, '다음'), isFalse);

    await tap(tester, find.text('시간대'));
    expect(isEnabled(tester, '확인'), isFalse);
    await tap(tester, find.text('아침'));
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '시간대'), '아침');
    expect(isEnabled(tester, '다음'), isTrue);
  });

  testWidgets('체크만 하는 추천 루틴은 하루 목표를 보이지 않는다', (tester) async {
    await pump(tester, catalog: checkOnly);
    expect(find.text('체크하기는 언제, 얼마나 할까요?', findRichText: true), findsOneWidget);
    expect(find.text('하루 목표'), findsNothing);
  });

  testWidgets('일기 쓰기처럼 시작만 하는 루틴은 줄 수를 고를 수 있다', (tester) async {
    await pump(tester, catalog: diary);
    expect(valueOf(tester, '하루 목표'), '3줄');
    await tap(tester, find.text('하루 목표'));
    await tap(tester, find.text('2'));
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '하루 목표'), '2줄');
  });

  testWidgets('추천 루틴은 단위를 바꿀 수 없고 목표만 고른다', (tester) async {
    await pump(tester, catalog: meditation);
    await tap(tester, find.text('하루 목표'));
    expect(find.text('횟수'), findsNothing);
    await tap(tester, find.text('15'));
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '하루 목표'), '15분');
  });

  testWidgets('목표 바퀴를 밀어서 고르고, 그냥 닫으면 바뀌지 않는다', (tester) async {
    await pump(tester, catalog: meditation);
    await tap(tester, find.text('하루 목표'));
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -72));
    await tester.pumpAndSettle();
    await tap(tester, find.bySemanticsLabel('닫기').last);
    expect(valueOf(tester, '하루 목표'), '10분');

    await tap(tester, find.text('하루 목표'));
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -72));
    await tester.pumpAndSettle();
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '하루 목표'), isNot('10분'));
  });

  testWidgets('직접 입력한 루틴은 1회로 시작하고 시간·횟수·체크로 바꾼다', (tester) async {
    await pump(tester, custom: '비타민 챙기기');
    expect(find.text('비타민 챙기기\n언제, 얼마나 할까요?', findRichText: true), findsOneWidget);
    expect(valueOf(tester, '하루 목표'), '1회');

    await tap(tester, find.text('하루 목표'));
    await tap(tester, find.text('시간'));
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '하루 목표'), '15분');

    await tap(tester, find.text('하루 목표'));
    await tap(tester, find.text('체크'));
    expect(find.text('실천한 날에 체크만 하면 돼요'), findsOneWidget);
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '하루 목표'), '체크');
  });

  testWidgets('방식을 바꿨다가 돌아와도 고른 목표가 남아 있다', (tester) async {
    await pump(tester, custom: '비타민 챙기기');
    await tap(tester, find.text('하루 목표'));
    await tap(tester, find.text('3'));
    await tap(tester, find.text('체크'));
    await tap(tester, find.text('횟수'));
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '하루 목표'), '3회');
  });

  testWidgets('요일을 직접 고르고, 하나도 없으면 확인할 수 없다', (tester) async {
    await pump(tester, catalog: meditation);
    await tap(tester, find.text('반복 요일'));
    await tap(tester, find.text('평일'));
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '반복 요일'), '평일');

    await tap(tester, find.text('반복 요일'));
    await tap(tester, find.text('직접 고르기'));
    expect(isEnabled(tester, '확인'), isFalse);
    for (final day in ['금', '월', '수', '화', '화']) {
      await tap(tester, find.text(day));
    }
    expect(find.text('월, 수, 금'), findsOneWidget);
    await tap(tester, find.text('확인'));
    expect(valueOf(tester, '반복 요일'), '월, 수, 금');
  });

  testWidgets('저장하는 동안에는 다시 누르거나 돌아갈 수 없고, 끝나면 넘어간다', (tester) async {
    final response = Completer<http.Response>();
    var backs = 0;
    var dones = 0;
    await pump(
      tester,
      catalog: meditation,
      respond: () => response.future,
      onBack: () => backs++,
      onDone: () => dones++,
    );
    await pickMorning(tester);
    await tester.tap(find.text('다음'));
    await tester.pump();
    expect(isEnabled(tester, '저장하고 있어요'), isFalse);
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    expect((backs, dones), (0, 0));

    response.complete(
      http.Response('{"isSuccess":true,"code":"CREATED","message":"","result":{"id":"id-1"}}', 201),
    );
    await tester.pumpAndSettle();
    expect((backs, dones), (0, 1));
  });

  testWidgets('버튼이 꺼지기 전에 두 번 눌러도 저장이 끝난 뒤 한 번만 넘어간다', (tester) async {
    final response = Completer<http.Response>();
    var dones = 0;
    await pump(tester, catalog: meditation, respond: () => response.future, onDone: () => dones++);
    await pickMorning(tester);
    await tester.tap(find.text('다음'));
    await tester.tap(find.text('다음'));
    await tester.pump();
    expect(dones, 0);

    response.complete(
      http.Response('{"isSuccess":true,"code":"CREATED","message":"","result":{"id":"id-1"}}', 201),
    );
    await tester.pumpAndSettle();
    expect(dones, 1);
  });

  testWidgets('저장에 실패하면 이유를 보여 주고 다시 누를 수 있다', (tester) async {
    var dones = 0;
    await pump(
      tester,
      catalog: meditation,
      respond: () => throw http.ClientException('끊김'),
      onDone: () => dones++,
    );
    await pickMorning(tester);
    await tap(tester, find.text('다음'));
    expect(find.text('연결이 원활하지 않아요. 인터넷을 확인하고 다시 시도해 주세요.'), findsOneWidget);
    expect(isEnabled(tester, '다음'), isTrue);
    expect(dones, 0);
  });

  testWidgets('VoiceOver로 목표를 위아래로 쓸어 바꾼다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, catalog: meditation);
    await tap(tester, find.text('하루 목표'));
    final wheel = find.semantics.byValue('10분');
    expect(wheel, findsOne);
    tester.semantics.increase(wheel);
    await tester.pumpAndSettle();
    expect(find.semantics.byValue('15분'), findsOne);
    semantics.dispose();
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(840, 700), 1.0),
    (const Size(840, 700), 2.0),
  ]) {
    testWidgets('너비 ${size.width.toInt()}, 글자 $scale배에서 화면과 시트가 잘리지 않는다', (tester) async {
      setView(tester, size, textScale: scale);
      await pump(tester, custom: '가나다라마바사아자차카타파하거너');
      expect(tester.takeException(), isNull);

      await tap(tester, find.text('하루 목표'));
      for (final unit in ['시간', '체크', '횟수']) {
        await tap(tester, find.text(unit));
        expect(tester.takeException(), isNull, reason: unit);
      }
      await tap(tester, find.text('확인'));

      await tap(tester, find.text('시간대'));
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('상관없어요')).height, lessThan(50 * scale));
      await tap(tester, find.text('상관없어요'));
      await tap(tester, find.text('확인'));

      await tap(tester, find.text('반복 요일'));
      await tap(tester, find.text('직접 고르기'));
      for (final day in ['월', '일']) {
        final target = find.ancestor(of: find.text(day), matching: find.byType(GestureDetector));
        expect(tester.getSize(target.first).shortestSide, greaterThanOrEqualTo(44));
        await tap(tester, find.text(day));
      }
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('확인'));
      expect(valueOf(tester, '반복 요일'), '월, 일');
      expect(isEnabled(tester, '다음'), isTrue);
    });
  }
}
