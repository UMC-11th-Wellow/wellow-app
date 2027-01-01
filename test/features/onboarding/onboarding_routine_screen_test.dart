import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/network/mock_api.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_routine_icons.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_routine_tile.dart';

void main() {
  Future<List<CatalogRoutine>> mockCatalog() async {
    final result = await ApiClient(
      createMockApi(),
      baseUrl: 'https://mock.invalid/v1',
    ).get('/routines/catalog');
    final items = (result! as Map<String, Object?>)['items']! as List<Object?>;
    return items.map(CatalogRoutine.fromJson).nonNulls.toList();
  }

  Widget app(ProviderContainer container, {VoidCallback? onNext}) => UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: OnboardingRoutineScreen(onBack: () {}, onNext: onNext ?? () {}),
    ),
  );

  Future<void> pump(
    WidgetTester tester, {
    Set<RoutineCategory> categories = const {RoutineCategory.body, RoutineCategory.mind},
    FutureOr<List<CatalogRoutine>> Function()? load,
    VoidCallback? onNext,
  }) async {
    final catalog = await tester.runAsync(mockCatalog) ?? const [];
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [routineCatalogProvider.overrideWith((ref) => load?.call() ?? catalog)],
    );
    addTearDown(container.dispose);
    categories.forEach(container.read(onboardingCategoriesProvider.notifier).toggle);
    await tester.pumpWidget(app(container, onNext: onNext));
    await tester.pump();
  }

  void setView(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44);
    tester.view.viewPadding = const FakeViewPadding(top: 44);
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

  OnboardingRoutineTile tile(WidgetTester tester, String name) =>
      tester.widget(find.widgetWithText(OnboardingRoutineTile, name));

  bool isEnabled(WidgetTester tester, String label) =>
      tester.widget<WellowButton>(find.widgetWithText(WellowButton, label)).onPressed != null;

  Future<void> addCustom(WidgetTester tester, String name) async {
    await tap(tester, find.text('루틴 직접 추가하기'));
    await tester.enterText(find.byType(TextField), name);
    await tester.pump();
    await tap(tester, find.text('추가하기'));
  }

  testWidgets('추천 루틴 24개의 아이콘이 모두 앱에 들어 있다', (tester) async {
    final catalog = await tester.runAsync(mockCatalog) ?? const [];
    expect(catalog.map((r) => r.code).toSet(), WellowRoutineIcons.names.keys.toSet());
    for (final icon in WellowRoutineIcons.names.values) {
      final data = await rootBundle.load('assets/icons/ic_routine_$icon.svg');
      expect(data.lengthInBytes, greaterThan(0), reason: icon);
    }
  });

  testWidgets('고른 영역의 추천 루틴만 보인다', (tester) async {
    await pump(tester, categories: {RoutineCategory.sleep});
    expect(find.text('수면'), findsOneWidget);
    expect(find.byType(OnboardingRoutineTile), findsNWidgets(4));
    expect(find.text('조명 낮추기'), findsOneWidget);
    expect(find.text('산책'), findsNothing);
  });

  testWidgets('2개를 고르면 나머지는 골라지지 않고 직접 추가도 숨긴다', (tester) async {
    var nextCount = 0;
    await pump(tester, onNext: () => nextCount++);
    expect(isEnabled(tester, '다음 (0/2)'), isFalse);

    await tap(tester, find.text('산책'));
    expect(isEnabled(tester, '다음 (1/2)'), isTrue);
    await tap(tester, find.text('명상'));
    await tap(tester, find.text('호흡'));
    expect(tile(tester, '호흡').isSelected, isFalse);
    expect(tile(tester, '호흡').onTap, isNull);
    expect(find.text('루틴 직접 추가하기'), findsNothing);
    await tester.tap(find.text('다음 (2/2)'));
    expect(nextCount, 1);

    await tap(tester, find.text('산책'));
    expect(find.text('다음 (1/2)'), findsOneWidget);
    expect(find.text('루틴 직접 추가하기'), findsOneWidget);
  });

  testWidgets('직접 추가한 루틴이 고른 수에 들어가고, 지우면 빠진다', (tester) async {
    await pump(tester);
    await addCustom(tester, '아침에 일어나서 비타민 챙기기');
    expect(find.text('직접 추가한 루틴'), findsOneWidget);
    expect(find.text('다음 (1/2)'), findsOneWidget);
    await tap(tester, find.byTooltip('아침에 일어나서 비타민 챙기기 지우기'));
    expect(find.text('직접 추가한 루틴'), findsNothing);
    expect(find.text('다음 (0/2)'), findsOneWidget);
  });

  testWidgets('직접 입력은 16자까지 쓸 수 있고, 공백뿐이면 추가할 수 없다', (tester) async {
    await pump(tester);
    await tap(tester, find.text('루틴 직접 추가하기'));
    expect(find.text('0/16'), findsOneWidget);
    expect(isEnabled(tester, '추가하기'), isFalse);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(isEnabled(tester, '추가하기'), isFalse);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), '가' * 20);
    await tester.pump();
    expect(find.text('16/16'), findsOneWidget);
    expect(isEnabled(tester, '추가하기'), isTrue);

    await tap(tester, find.byTooltip('닫기'));
    expect(find.byType(TextField), findsNothing);
    expect(find.text('다음 (0/2)'), findsOneWidget);
  });

  testWidgets('불러오는 동안 진행 표시가 나온다', (tester) async {
    await pump(tester, load: () => Completer<List<CatalogRoutine>>().future);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('불러오지 못하면 다시 시도할 수 있고, 그동안에도 직접 추가할 수 있다', (tester) async {
    var calls = 0;
    await pump(
      tester,
      load: () async {
        if (calls++ == 0) throw const ApiException(ApiException.networkError);
        return const [
          CatalogRoutine(
            code: 'walk',
            category: RoutineCategory.body,
            name: '산책',
            goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
          ),
        ];
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('산책'), findsNothing);
    expect(find.text('루틴 직접 추가하기'), findsOneWidget);
    await tap(tester, find.text('다시 시도'));
    expect(find.text('산책'), findsOneWidget);
  });

  testWidgets('다시 불러오지 못해도 이미 고른 추천 루틴을 보고 해제할 수 있다', (tester) async {
    var fails = false;
    await pump(
      tester,
      load: () async {
        if (fails) throw const ApiException(ApiException.networkError);
        return const [
          CatalogRoutine(
            code: 'body_walk',
            category: RoutineCategory.body,
            name: '산책',
            goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
          ),
          CatalogRoutine(
            code: 'mind_breath',
            category: RoutineCategory.mind,
            name: '호흡',
            goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
          ),
        ];
      },
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('산책'));

    // 영역 화면으로 돌아갔다가 다시 들어온 것과 같다.
    fails = true;
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingRoutineScreen)),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SizedBox()),
    );
    await tester.pumpAndSettle();
    await container.pump();
    await tester.pumpWidget(app(container));
    await tester.pumpAndSettle();
    expect(find.text('다시 시도'), findsOneWidget);
    expect(find.text('호흡'), findsNothing);
    expect(tile(tester, '산책').isSelected, isTrue);

    await tap(tester, find.text('산책'));
    expect(find.text('다음 (0/2)'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });

  testWidgets('추천할 루틴이 없으면 안내가 나온다', (tester) async {
    await pump(tester, load: () => const []);
    expect(find.text('추천할 루틴이 아직 없어요. 직접 추가해 보세요.'), findsOneWidget);
  });

  testWidgets('Figma F1-07과 같은 자리에 놓인다', (tester) async {
    setView(tester, const Size(360, 812));
    await pump(tester);
    Rect rect(String name) => tester.getRect(find.widgetWithText(OnboardingRoutineTile, name));
    expect(tester.getTopLeft(find.text('어떤 루틴부터 해볼까요?')), const Offset(20, 128));
    expect(rect('산책'), const Rect.fromLTWH(20, 240, 156, 56));
    expect(rect('영양제'), const Rect.fromLTWH(184, 304, 156, 56));
    // Figma는 422·580이지만 간격은 4의 배수만 쓴다.
    expect(rect('명상').top, closeTo(422, 4));
    expect(tester.getTopLeft(find.text('산책')).dx, 60);
  });

  testWidgets('VoiceOver가 루틴 이름과 골랐는지, 고를 수 있는지를 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    await tap(tester, find.text('산책'));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await addCustom(tester, '요가');
    expect(
      tester.getSemantics(find.text('산책')),
      isSemantics(label: '산책', hasCheckedState: true, isChecked: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('호흡')),
      isSemantics(
        label: '호흡',
        hasCheckedState: true,
        isChecked: false,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  for (final size in const [Size(320, 568), Size(840, 700)]) {
    testWidgets('${size.width.toInt()}pt·글자 2배에서 키보드가 올라와도 직접 추가할 수 있다', (tester) async {
      setView(tester, size, textScale: 2);
      await pump(tester, categories: {RoutineCategory.sleep, RoutineCategory.relationship});
      await tap(tester, find.text('루틴 직접 추가하기'));
      const keyboard = 260.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.enterText(find.byType(TextField), '아침에 일어나서 비타민 챙기기');
      await tester.pump();
      await tester.ensureVisible(find.text('추가하기'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.widgetWithText(WellowButton, '추가하기')).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
      await tester.tap(find.text('추가하기'));
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.text('아침에 일어나서 비타민 챙기기'), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (final paragraph in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
        expect(paragraph.didExceedMaxLines, isFalse);
      }
    });
  }
}
