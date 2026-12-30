import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_category_tile.dart';

void main() {
  const labels = ['몸', '마음', '수면', '관계', '취미', '공간'];

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    VoidCallback? onBack,
    VoidCallback? onNext,
  }) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingCategoryScreen(onBack: onBack ?? () {}, onNext: onNext ?? () {}),
        ),
      ),
    );
    return container;
  }

  void setView(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pump();
  }

  OnboardingCategoryTile tile(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(OnboardingCategoryTile, label));

  bool isNextEnabled(WidgetTester tester) =>
      tester.widget<WellowButton>(find.byType(WellowButton)).onPressed != null;

  testWidgets('영역 아이콘이 앱에 들어 있다', (tester) async {
    await pump(tester);
    for (final label in labels) {
      final data = await rootBundle.load(tile(tester, label).iconAsset);
      expect(data.lengthInBytes, greaterThan(0), reason: label);
    }
  });

  testWidgets('처음에는 아무것도 안 골라져 있고, 하나를 고르면 다음이 켜지고 풀면 꺼진다', (tester) async {
    await pump(tester);
    for (final label in labels) {
      expect(tile(tester, label).isSelected, isFalse, reason: label);
    }
    expect(isNextEnabled(tester), isFalse);

    await tap(tester, '마음');
    expect(tile(tester, '마음').isSelected, isTrue);
    expect(isNextEnabled(tester), isTrue);

    await tap(tester, '마음');
    expect(tile(tester, '마음').isSelected, isFalse);
    expect(isNextEnabled(tester), isFalse);
  });

  testWidgets('2개를 고르면 나머지는 골라지지 않고, 하나를 풀면 다시 고를 수 있다', (tester) async {
    final container = await pump(tester);
    await tap(tester, '몸');
    await tap(tester, '마음');
    await tap(tester, '수면');
    expect(container.read(onboardingCategoriesProvider), {
      RoutineCategory.body,
      RoutineCategory.mind,
    });
    for (final label in ['수면', '관계', '취미', '공간']) {
      expect(tile(tester, label).onTap, isNull, reason: label);
    }

    await tap(tester, '몸');
    await tap(tester, '공간');
    expect(container.read(onboardingCategoriesProvider), {
      RoutineCategory.mind,
      RoutineCategory.space,
    });
  });

  test('화면을 거치지 않아도 2개를 넘게 기억하지 않는다', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    RoutineCategory.values.forEach(container.read(onboardingCategoriesProvider.notifier).toggle);
    expect(container.read(onboardingCategoriesProvider), hasLength(2));
  });

  testWidgets('다음과 뒤로 가기를 누르면 알려 준다', (tester) async {
    var backCount = 0;
    var nextCount = 0;
    await pump(tester, onBack: () => backCount++, onNext: () => nextCount++);
    await tester.tap(find.text('다음'));
    expect(nextCount, 0);
    await tap(tester, '취미');
    await tester.tap(find.text('다음'));
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    expect((nextCount, backCount), (1, 1));
  });

  testWidgets('Figma F1-06과 같은 자리에 놓인다', (tester) async {
    setView(tester, const Size(360, 760));
    await pump(tester);
    Rect rect(String label) => tester.getRect(find.widgetWithText(OnboardingCategoryTile, label));
    expect(tester.getTopLeft(find.text('요즘 어떤 걸 챙기고 싶어요?')), const Offset(20, 128));
    expect(rect('몸'), const Rect.fromLTWH(20, 208, 156, 120));
    expect(rect('마음'), const Rect.fromLTWH(184, 208, 156, 120));
    expect(rect('공간'), const Rect.fromLTWH(184, 464, 156, 120));
  });

  testWidgets('VoiceOver가 영역 이름과 골랐는지, 고를 수 있는지를 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    await tap(tester, '몸');
    await tap(tester, '마음');
    expect(
      tester.getSemantics(find.text('몸')),
      isSemantics(
        label: '몸',
        hasCheckedState: true,
        isChecked: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('수면')),
      isSemantics(
        label: '수면',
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
    testWidgets('${size.width.toInt()}pt·글자 2배에서 잘리지 않고 마지막 영역까지 고를 수 있다', (tester) async {
      setView(tester, size, textScale: 2);
      await pump(tester);
      expect(tester.takeException(), isNull);
      for (final paragraph in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
        expect(paragraph.didExceedMaxLines, isFalse);
      }
      await tap(tester, '공간');
      expect(tile(tester, '공간').isSelected, isTrue);
    });
  }
}
