import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/my/data/my_profile.dart';
import 'package:wellow_app/features/my/data/my_repository.dart';
import 'package:wellow_app/features/my/my.dart';

import 'my_test_app.dart';

/// 저장 요청을 기록하고, [saveResult]가 끝날 때까지 저장을 붙잡아 둔다.
class _RecordingRepository implements MyRepository {
  final saved = <String?>[];
  Completer<void>? saveResult;

  @override
  Future<MyProfile> fetchProfile() async => FakeMyRepository.sample;

  @override
  Future<void> updateCallName(String? callName) async {
    saved.add(callName);
    await saveResult?.future;
  }
}

/// 프로필을 [profile]이 끝날 때까지 불러오지 않는다.
class _SlowProfileRepository extends _RecordingRepository {
  final profile = Completer<MyProfile>();

  @override
  Future<MyProfile> fetchProfile() => profile.future;
}

void main() {
  Future<void> openFromMy(WidgetTester tester, MyRepository repository) async {
    await tester.pumpWidget(myTestApp(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('부르는 이름'));
    await tester.pumpAndSettle();
  }

  WellowButton saveButton(WidgetTester tester) =>
      tester.widget<WellowButton>(find.widgetWithText(WellowButton, '저장'));

  testWidgets('지금 부르는 이름이 입력칸에 들어 있다', (tester) async {
    await openFromMy(tester, _RecordingRepository());
    expect(find.text('어떻게 불러 드릴까요?'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, '조이');
    expect(find.text('2/10'), findsOneWidget);
  });

  testWidgets('저장하면 새 이름을 보내고 마이 화면에 새 이름이 보인다', (tester) async {
    final repository = _RecordingRepository();
    await openFromMy(tester, repository);

    await tester.enterText(find.byType(TextField), '다은');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(repository.saved, ['다은']);
    expect(find.byType(CallNameScreen), findsNothing);
    expect(find.text('다은'), findsNWidgets(2));
  });

  testWidgets('비워 두고 저장하면 이름 없음(null)으로 저장한다', (tester) async {
    final repository = _RecordingRepository();
    await openFromMy(tester, repository);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(repository.saved, [null]);
  });

  testWidgets('앞뒤 공백은 빼고 저장하고, 공백만 있으면 이름 없음으로 저장한다', (tester) async {
    final repository = _RecordingRepository();
    await openFromMy(tester, repository);

    await tester.enterText(find.byType(TextField), '  다은  ');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('다은'), findsNWidgets(2));

    await tester.tap(find.text('부르는 이름'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(repository.saved, ['다은', null]);
  });

  testWidgets('10자를 넘게 입력할 수 없다', (tester) async {
    await openFromMy(tester, _RecordingRepository());
    await tester.enterText(find.byType(TextField), '가나다라마바사아자차카');
    await tester.pump();
    expect(find.text('10/10'), findsOneWidget);
  });

  testWidgets('저장하는 동안에는 저장 버튼을 다시 누를 수 없다', (tester) async {
    final repository = _RecordingRepository()..saveResult = Completer<void>();
    await openFromMy(tester, repository);

    await tester.tap(find.text('저장'));
    await tester.pump();
    expect(saveButton(tester).onPressed, isNull);

    repository.saveResult?.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('저장에 실패하면 화면에 남아 오류를 알리고 다시 저장할 수 있다', (tester) async {
    final repository = _RecordingRepository()..saveResult = Completer<void>();
    await openFromMy(tester, repository);

    await tester.tap(find.text('저장'));
    await tester.pump();
    repository.saveResult?.completeError(const ApiException(ApiException.networkError));
    await tester.pumpAndSettle();

    expect(find.byType(CallNameScreen), findsOneWidget);
    expect(find.text('연결이 원활하지 않아요. 인터넷을 확인하고 다시 시도해 주세요.'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('뒤로 가기를 누르면 저장하지 않고 마이 화면으로 돌아간다', (tester) async {
    final repository = _RecordingRepository();
    await openFromMy(tester, repository);
    await tester.enterText(find.byType(TextField), '다은');
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();

    expect(repository.saved, isEmpty);
    expect(find.byType(MyScreen), findsOneWidget);
    expect(find.text('다은'), findsNothing);
  });

  testWidgets('저장하는 동안에는 뒤로 갈 수 없고, 저장이 끝나면 마이 화면으로 한 번만 돌아간다', (tester) async {
    final repository = _RecordingRepository()..saveResult = Completer<void>();
    await openFromMy(tester, repository);
    await tester.enterText(find.byType(TextField), '다은');
    await tester.tap(find.text('저장'));
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(find.byType(CallNameScreen), findsOneWidget);

    repository.saveResult?.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CallNameScreen), findsNothing);
    expect(find.byType(MyScreen), findsOneWidget);
  });

  testWidgets(
    '한글을 조합하는 중에 11자가 들어가도 10자까지만 저장한다',
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    (tester) async {
      final repository = _RecordingRepository();
      await openFromMy(tester, repository);
      await tester.showKeyboard(find.byType(TextField));
      // iPhone은 조합 중인 글자를 길이 제한보다 먼저 받아 둔다.
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '가나다라마바사아자차카',
          selection: TextSelection.collapsed(offset: 11),
          composing: TextRange(start: 10, end: 11),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();

      expect(repository.saved, ['가나다라마바사아자차']);
    },
  );

  testWidgets('주소로 바로 들어와도 이름을 불러온 뒤에야 저장할 수 있고, 불러온 이름이 입력칸에 들어간다', (tester) async {
    final repository = _SlowProfileRepository();
    await tester.pumpWidget(myTestApp(repository, initialLocation: CallNameScreen.path));
    await tester.pump();
    expect(saveButton(tester).onPressed, isNull);

    repository.profile.complete(FakeMyRepository.sample);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, '조이');
    expect(saveButton(tester).onPressed, isNotNull);
  });

  for (final size in const [Size(320, 568), Size(840, 700)]) {
    testWidgets('글자를 2배로 키워도 ${size.width.toInt()}pt 화면에서 잘리지 않는다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        myTestApp(_RecordingRepository(), initialLocation: CallNameScreen.path),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
