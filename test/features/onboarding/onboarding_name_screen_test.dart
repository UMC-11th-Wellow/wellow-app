import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_name_field.dart';

void main() {
  // 테스트마다 setUp에서 새로 만들어 앞 테스트의 이름이 남지 않게 한다.
  late ProviderContainer container;
  var nextCount = 0;
  var backCount = 0;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    nextCount = 0;
    backCount = 0;
  });

  void setView(WidgetTester tester, Size size, {double keyboard = 0, double textScale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44);
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OnboardingNameScreen(onBack: () => backCount++, onNext: () => nextCount++),
      ),
    ),
  );

  Future<void> enterName(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextField), name);
    await tester.pump();
  }

  bool isNextEnabled(WidgetTester tester) =>
      tester.widget<WellowButton>(find.byType(WellowButton)).onPressed != null;

  test('웰리 그림이 앱에 들어 있다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = await rootBundle.load('assets/images/img_welly_greeting.png');
    expect(data.lengthInBytes, greaterThan(0));
  });

  testWidgets('처음에는 다음이 꺼져 있고, 이름을 쓰면 켜지면서 건너뛰기가 사라진다', (tester) async {
    await pump(tester);
    expect(isNextEnabled(tester), isFalse);
    expect(find.text('건너뛰기'), findsOneWidget);
    expect(find.text('0/10'), findsOneWidget);

    await enterName(tester, '조이');
    expect(isNextEnabled(tester), isTrue);
    expect(find.text('건너뛰기'), findsNothing);
    expect(find.text('2/10'), findsOneWidget);
  });

  testWidgets('공백만 쓰면 다음이 켜지지 않는다', (tester) async {
    await pump(tester);
    await enterName(tester, '   ');
    expect(isNextEnabled(tester), isFalse);
    expect(find.text('건너뛰기'), findsOneWidget);
  });

  testWidgets('다음을 누르면 앞뒤 공백을 지운 이름을 기억하고 넘어간다', (tester) async {
    await pump(tester);
    await enterName(tester, ' 조이 ');
    await tester.tap(find.text('다음'));
    expect(container.read(onboardingNameProvider), '조이');
    expect(nextCount, 1);
  });

  testWidgets('건너뛰기를 누르면 이름 없이 넘어간다', (tester) async {
    container.read(onboardingNameProvider.notifier).save('조이');
    await pump(tester);
    await enterName(tester, '');
    await tester.tap(find.text('건너뛰기'));
    expect(container.read(onboardingNameProvider), isNull);
    expect(nextCount, 1);
  });

  testWidgets('다시 돌아오면 전에 쓴 이름이 남아 있다', (tester) async {
    container.read(onboardingNameProvider.notifier).save('조이');
    await pump(tester);
    expect(find.text('조이'), findsOneWidget);
    expect(isNextEnabled(tester), isTrue);
  });

  testWidgets('뒤로 가기를 누르면 onBack이 불린다', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    expect(backCount, 1);
  });

  testWidgets('10자를 넘게 쓸 수 없고 이모지는 서버처럼 센다', (tester) async {
    await pump(tester);
    await enterName(tester, '가나다라마바사아자차카타');
    expect(find.text('10/10'), findsOneWidget);
    await enterName(tester, '👍🏻조이');
    expect(find.text('4/10'), findsOneWidget);
    // 가족 이모지는 서버가 7자로 센다. 두 번째는 넘치므로 쪼개지 않고 통째로 뺀다.
    await enterName(tester, '👨‍👩‍👧‍👦👨‍👩‍👧‍👦');
    expect(find.text('👨‍👩‍👧‍👦'), findsOneWidget);
    expect(find.text('7/10'), findsOneWidget);
  });

  testWidgets('iPhone에서 글자를 조합하는 중에 다음을 눌러도 10자까지만 기억한다', (tester) async {
    await pump(tester);
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '가나다라마바사아자차카',
        selection: TextSelection.collapsed(offset: 11),
        composing: TextRange(start: 0, end: 11),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('다음'));
    expect(container.read(onboardingNameProvider), '가나다라마바사아자차');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  test('10자로 자른 끝에 공백이 남으면 지우고, 이모지는 쪼개지 않는다', () {
    expect(OnboardingNameNotifier.normalize('가나다라마바사아자 차'), '가나다라마바사아자');
    expect(OnboardingNameNotifier.normalize('👍🏻' * 11), '👍🏻' * 5);
    expect(OnboardingNameNotifier.normalize('👨‍👩‍👧‍👦조이👨‍👩‍👧‍👦'), '👨‍👩‍👧‍👦조이');
  });

  testWidgets('키보드의 다음은 이름이 있을 때만 넘어가고, 없으면 키보드를 닫지 않는다', (tester) async {
    await pump(tester);
    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(nextCount, 0);
    expect(tester.testTextInput.isVisible, isTrue);

    await enterName(tester, '조이');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(nextCount, 1);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('입력칸을 누르면 주황 테두리가 생긴다', (tester) async {
    Color? borderColor() {
      final box = tester.widget<Container>(
        find.descendant(of: find.byType(OnboardingNameField), matching: find.byType(Container)),
      );
      return switch (box.decoration) {
        BoxDecoration(border: Border(:final top)) => top.color,
        _ => null,
      };
    }

    await pump(tester);
    expect(borderColor(), WellowColors.surfaceLowest);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(borderColor(), WellowColors.primary);
  });

  testWidgets('글자 수를 눌러도 입력이 시작된다', (tester) async {
    await pump(tester);
    await tester.tap(find.text('0/10'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('Figma F1-04와 같은 자리에 놓인다', (tester) async {
    setView(tester, const Size(360, 800));
    await pump(tester);
    expect(tester.getTopLeft(find.text('뭐라고 불러 드릴까요?')), const Offset(20, 128));
    expect(tester.getRect(find.byType(OnboardingNameField)), const Rect.fromLTWH(20, 445, 320, 54));
    expect(tester.getTopRight(find.text('건너뛰기')).dx, 360 - 16);
  });

  testWidgets('키보드가 올라와도 F1-04a처럼 입력칸과 버튼이 보인다', (tester) async {
    setView(tester, const Size(360, 800), keyboard: 290);
    await pump(tester);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byType(OnboardingNameField));
    final button = tester.getRect(find.byType(WellowButton));
    expect(field.top, closeTo(322, 1));
    expect(button.bottom, 800 - 290 - 16);
    expect(field.bottom, lessThan(button.top));
  });

  testWidgets('VoiceOver가 입력칸 이름을 한 번만 읽고 쓴 이름도 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    SemanticsData field() => tester.getSemantics(find.byType(EditableText)).getSemanticsData();
    expect(field().label, '웰리가 부를 이름');
    await enterName(tester, '조이');
    expect(field().label, '웰리가 부를 이름');
    expect(field().value, '조이');
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  for (final size in const [Size(320, 568), Size(840, 700)]) {
    for (final keyboard in const [0.0, 260.0]) {
      testWidgets('${size.width.toInt()}pt·글자 2배·키보드 ${keyboard.toInt()}에서 잘리지 않는다', (
        tester,
      ) async {
        setView(tester, size, keyboard: keyboard, textScale: 2);
        await pump(tester);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final paragraph in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          expect(paragraph.didExceedMaxLines, isFalse);
        }
        // 입력칸을 누르면 스크롤되어 버튼 위에 보인다.
        await tester.showKeyboard(find.byType(TextField));
        await tester.pumpAndSettle();
        final input = tester.getRect(find.byType(EditableText));
        expect(input.bottom, lessThanOrEqualTo(tester.getRect(find.byType(WellowButton)).top));
        expect(input.top, greaterThanOrEqualTo(44 + 56));
      });
    }
  }
}
