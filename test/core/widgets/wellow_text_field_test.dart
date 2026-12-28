import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/wellow_text_field.dart';

void main() {
  Future<TextEditingController> pump(WidgetTester tester, {String text = ''}) async {
    final controller = TextEditingController(text: text);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WellowTextField(
            controller: controller,
            maxLength: 10,
            semanticLabel: '어떻게 불러 드릴까요?',
          ),
        ),
      ),
    );
    return controller;
  }

  testWidgets('쓴 글자 수와 최대 글자 수를 보여 준다', (tester) async {
    await pump(tester, text: '조이');
    expect(find.text('2/10'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '웰리');
    await tester.pump();
    expect(find.text('2/10'), findsOneWidget);
  });

  testWidgets('최대 글자 수를 넘게 쓸 수 없다', (tester) async {
    final controller = await pump(tester);
    await tester.enterText(find.byType(TextField), '가나다라마바사아자차카타');
    await tester.pump();
    expect(controller.text, '가나다라마바사아자차');
    expect(find.text('10/10'), findsOneWidget);
  });

  testWidgets('이모지처럼 여러 코드로 된 글자도 한 글자로 센다', (tester) async {
    await pump(tester, text: '👍🏻조이');
    expect(find.text('3/10'), findsOneWidget);
  });

  testWidgets('VoiceOver가 입력칸 이름을 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, text: '조이');
    expect(find.bySemanticsLabel(RegExp('어떻게 불러 드릴까요')), findsWidgets);
    handle.dispose();
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pump(tester, text: '가나다라마바사아자차');
    expect(tester.takeException(), isNull);
  });

  testWidgets('VoiceOver가 글 쓰는 칸 하나에서 이름과 쓴 글을 같이 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, text: '조이');
    final data = tester.getSemantics(find.byType(EditableText)).getSemanticsData();
    expect(data.flagsCollection.isTextField, isTrue);
    expect(data.label, '어떻게 불러 드릴까요?');
    expect(data.value, '조이');
    handle.dispose();
  });
}
