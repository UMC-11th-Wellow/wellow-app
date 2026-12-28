import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/widgets/wellow_notice.dart';

void main() {
  testWidgets('되돌릴 수 없는 일을 알릴 때는 제목이 빨간색이다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WellowNotice(
            title: '지난 기록은 남아요',
            body: '루틴을 삭제하면 되돌릴 수 없어요.',
            tone: WellowNoticeTone.caution,
          ),
        ),
      ),
    );
    expect(tester.widget<Text>(find.text('지난 기록은 남아요')).style?.color, WellowColors.pointRed);
  });

  testWidgets('Center 안에 넣어도 짧은 글은 최소 높이 100을 넘지 않는다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: WellowNotice(title: '알림', body: '짧은 안내'),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(WellowNotice)).height, WellowNotice.minHeight);
    // 짧은 글은 상자 위아래 가운데에 온다.
    final box = tester.getRect(find.byType(WellowNotice));
    final title = tester.getRect(find.text('알림'));
    final body = tester.getRect(find.text('짧은 안내'));
    expect(title.top - box.top, closeTo(box.bottom - body.bottom, 0.5));
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WellowNotice(title: '새 루틴을 추가하려면', body: '한 가지를 잠시 쉬거나 삭제해 주세요.\n삭제해도 지난 기록은 남아요.'),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('요금 안내는 옅은 살구색 바탕에 진한 주황 제목이다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WellowNotice(
            title: '월 12,900원',
            body: '연간 결제 시 118,800원 · 월 9,900원꼴',
            tone: WellowNoticeTone.price,
          ),
        ),
      ),
    );
    final box = tester.widget<Container>(find.byType(Container).first);
    expect((box.decoration! as BoxDecoration).color, WellowColors.noticePriceBg);
    expect(tester.widget<Text>(find.text('월 12,900원')).style?.color, WellowColors.primaryHigh);
  });
}
