import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_theme.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_choice.dart';
import 'package:wellow_app/features/routine/application/today_routines_notifier.dart';
import 'package:wellow_app/features/routine/presentation/routine_check_button.dart';
import 'package:wellow_app/features/routine/routine.dart';

Map<String, Object?> routine(
  String name, {
  String? status,
  int target = 10,
  String unit = 'time',
  String? unitLabel = '분',
  String group = 'today',
  String? label,
}) => {
  'id': name,
  'catalogCode': null,
  'name': name,
  'category': 'uncategorized',
  'unit': unit,
  'unitLabel': unitLabel,
  'currentTarget': target,
  'todayGroup': group,
  'todayStatus': status,
  'activeAdjustmentLabel': label,
};

http.Response reply(Object? result, [int status = 200, String code = 'OK']) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'isSuccess': status < 400,
      'code': code,
      'message': '저장하지 못했어요.',
      'result': result,
    }),
  ),
  status,
);

/// 서버를 흉내 낸다. 받은 저장 요청을 [saved]에 남긴다.
class FakeServer {
  FakeServer(this.items);

  List<Map<String, Object?>> items;
  final saved = <(String, Object?)>[];
  int fetchCount = 0;
  String serviceDate = '2026-11-26';

  /// 저장 요청에 줄 답. 없으면 바로 성공한다.
  Future<http.Response> Function()? onSave;
  http.Response? fetchFailure;

  /// 있으면 불러오기의 답을 이때까지 미룬다. 답의 내용은 요청을 받은 때의 것이다.
  Completer<void>? fetchGate;

  Future<http.Response> handle(http.Request request) async {
    if (request.method == 'PUT') {
      saved.add((Uri.decodeComponent(request.url.path), jsonDecode(request.body)));
      return await onSave?.call() ?? reply(null);
    }
    fetchCount++;
    final answer = fetchFailure ?? reply({'serviceDate': serviceDate, 'items': items});
    await fetchGate?.future;
    return answer;
  }
}

void main() {
  Future<void> pump(WidgetTester tester, FakeServer server, {VoidCallback? onAdd}) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(
            ApiClient(MockClient(server.handle), baseUrl: 'https://example.com/v1'),
          ),
        ],
        child: MaterialApp(
          theme: wellowTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoutineTodayScreen(onAdd: onAdd),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder check(String name) =>
      find.byWidgetPredicate((widget) => widget is RoutineCheckButton && widget.name == name);

  Future<void> choose(WidgetTester tester, String name, String result) async {
    await tester.tap(check(name));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(WellowChoice, result));
    await tester.pumpAndSettle();
  }

  void refetch(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(RoutineTodayScreen)))
          .invalidate(todayRoutinesProvider);

  testWidgets('날짜와 현황, 오늘 할 루틴을 보여 주고 완료와 조금 했어요를 함께 센다', (tester) async {
    await pump(
      tester,
      FakeServer([
        routine('스트레칭', status: 'done'),
        routine('산책', status: 'partial', target: 20),
        routine('독서', label: '이번 주만 20분에서 줄였어요'),
        routine('명상', status: 'missed'),
        routine('일기', group: 'off'),
      ]),
    );

    expect(find.text('11월 26일 목요일'), findsOneWidget);
    expect(find.text('2개 실천'), findsOneWidget);
    expect(find.text('전체 4개'), findsOneWidget);
    expect(find.text('산책 20분'), findsOneWidget);
    expect(find.text('조금 했어요'), findsOneWidget);
    expect(find.text('이번 주만 20분에서 줄였어요'), findsOneWidget);
    expect(find.text('못 했어요'), findsOneWidget);
    expect(find.text('일기 10분'), findsNothing);
    expect(find.text('오늘 안 하는 루틴 1개'), findsOneWidget);
  });

  testWidgets('아직 고르지 않은 루틴 가운데 첫 번째만 원을 주황으로 강조한다', (tester) async {
    await pump(
      tester,
      FakeServer([
        routine('산책', status: 'missed'),
        routine('독서', status: 'planned'),
        routine('명상', status: 'unsubmitted'),
      ]),
    );

    bool isNext(String name) => tester.widget<RoutineCheckButton>(check(name)).isNext;
    expect([isNext('산책'), isNext('독서'), isNext('명상')], [false, true, false]);
  });

  testWidgets('결과를 고르면 시트가 닫히고 바로 바뀌며, 기준일과 함께 저장한다', (tester) async {
    final server = FakeServer([routine('독서')]);
    await pump(tester, server);
    expect(find.text('0개 실천'), findsOneWidget);

    await tester.tap(check('독서'));
    await tester.pumpAndSettle();
    expect(find.text('오늘 독서는 어땠어요?'), findsOneWidget);
    expect(find.text('하루 목표 10분'), findsOneWidget);
    expect(find.text('10분을 채웠어요'), findsOneWidget);
    expect(find.text('오늘은 독서를 쉬었어요'), findsOneWidget);

    await tester.tap(find.text('했어요'));
    await tester.pumpAndSettle();
    expect(find.text('오늘 독서는 어땠어요?'), findsNothing);
    expect(find.text('1개 실천'), findsOneWidget);
    expect(server.saved.single.$1, '/v1/checkins/2026-11-26/routines/독서');
    expect(server.saved.single.$2, {'status': 'done'});
  });

  testWidgets('체크했던 루틴도 다시 열어 바꿀 수 있고, 같은 결과를 고르면 보내지 않는다', (tester) async {
    final server = FakeServer([routine('독서', status: 'done')]);
    await pump(tester, server);

    await choose(tester, '독서', '했어요');
    expect(server.saved, isEmpty);

    await choose(tester, '독서', '아직 안 했어요');
    expect(server.saved.single.$2, {'status': 'planned'});
    expect(find.text('0개 실천'), findsOneWidget);
  });

  testWidgets('저장하지 못하면 되돌리고 알려 주며 서버의 값을 다시 불러온다', (tester) async {
    final server = FakeServer([routine('독서')])
      ..onSave = () async => reply(null, 409, 'BACKFILL_NOT_ALLOWED');
    await pump(tester, server);

    await choose(tester, '독서', '했어요');
    expect(find.text('0개 실천'), findsOneWidget);
    expect(find.text('저장하지 못했어요.'), findsOneWidget);
    expect(server.fetchCount, 2);
  });

  testWidgets('저장하는 동안 그 루틴은 다시 누를 수 없고 다른 루틴은 고를 수 있다', (tester) async {
    final answer = Completer<http.Response>();
    final server = FakeServer([routine('독서'), routine('명상')])..onSave = () => answer.future;
    await pump(tester, server);

    await choose(tester, '독서', '했어요');
    expect(find.text('1개 실천'), findsOneWidget);
    expect(tester.widget<RoutineCheckButton>(check('독서')).onTap, isNull);

    server.onSave = null;
    await choose(tester, '명상', '했어요');
    expect(find.text('2개 실천'), findsOneWidget);

    answer.complete(reply(null));
    await tester.pumpAndSettle();
    expect(tester.widget<RoutineCheckButton>(check('독서')).onTap, isNotNull);
    expect(find.text('2개 실천'), findsOneWidget);
  });

  testWidgets('저장하는 중에 화면을 떠나도 오류가 나지 않는다', (tester) async {
    final answer = Completer<http.Response>();
    await pump(tester, FakeServer([routine('독서')])..onSave = () => answer.future);
    await choose(tester, '독서', '했어요');

    await tester.pumpWidget(const SizedBox());
    answer.complete(reply(null));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('체크만 하는 루틴은 목표를 보여 주지 않는다', (tester) async {
    await pump(tester, FakeServer([routine('Yoga', unit: 'check', unitLabel: null, target: 1)]));
    expect(find.text('Yoga'), findsOneWidget);

    await tester.tap(check('Yoga'));
    await tester.pumpAndSettle();
    expect(find.text('오늘 Yoga 어땠어요?'), findsOneWidget);
    expect(find.textContaining('하루 목표'), findsNothing);
    expect(find.text('오늘 실천했어요'), findsOneWidget);
  });

  testWidgets('앱으로 돌아오면 다시 불러온다', (tester) async {
    final server = FakeServer([routine('독서')]);
    await pump(tester, server);
    server.items = [routine('독서', status: 'done')];

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('1개 실천'), findsOneWidget);
  });

  testWidgets('저장하기 전 값을 불러오던 중이어도 고른 결과가 사라지지 않는다', (tester) async {
    final server = FakeServer([routine('독서')]);
    await pump(tester, server);
    final gate = server.fetchGate = Completer<void>();
    ProviderScope.containerOf(tester.element(find.byType(RoutineTodayScreen)))
        .invalidate(todayRoutinesProvider);
    await tester.pump();
    expect(server.fetchCount, 2);

    server.onSave = () async {
      server.items = [routine('독서', status: 'done')];
      return reply(null);
    };
    await choose(tester, '독서', '했어요');
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('1개 실천'), findsOneWidget);
    expect(server.fetchCount, 3);
  });

  testWidgets('저장이 끝나기 전에 다시 불러와도 고른 결과가 남고 다시 누를 수 없다', (tester) async {
    final answer = Completer<http.Response>();
    final server = FakeServer([routine('독서')])..onSave = () => answer.future;
    await pump(tester, server);
    await choose(tester, '독서', '했어요');

    refetch(tester);
    await tester.pumpAndSettle();
    expect(server.fetchCount, 2);
    expect(find.text('1개 실천'), findsOneWidget);
    expect(tester.widget<RoutineCheckButton>(check('독서')).onTap, isNull);

    answer.complete(reply(null));
    await tester.pumpAndSettle();
    expect(find.text('1개 실천'), findsOneWidget);
    expect(tester.widget<RoutineCheckButton>(check('독서')).onTap, isNotNull);
  });

  for (final (name, answer) in [
    ('성공해도', reply(null)),
    ('실패해도', reply(null, 500, 'INTERNAL_ERROR')),
  ]) {
    testWidgets('저장하는 중에 날짜가 바뀌면 저장에 $name 새 날짜의 결과는 그대로다', (tester) async {
      final save = Completer<http.Response>();
      final server = FakeServer([routine('독서')])..onSave = () => save.future;
      await pump(tester, server);
      await choose(tester, '독서', '했어요');

      server
        ..serviceDate = '2026-11-27'
        ..items = [routine('독서', status: 'partial')];
      refetch(tester);
      await tester.pumpAndSettle();
      expect(find.text('11월 27일 금요일'), findsOneWidget);
      expect(tester.widget<RoutineCheckButton>(check('독서')).onTap, isNotNull);

      // 실패하면 다시 불러오므로, 그 답이 오기 전의 화면을 본다.
      final gate = server.fetchGate = Completer<void>();
      save.complete(answer);
      await tester.pump();
      await tester.pump();
      expect(find.text('조금 했어요'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('조금 했어요'), findsOneWidget);
    });
  }

  testWidgets('시트를 연 사이 결과가 바뀌어도 고른 결과를 저장한다', (tester) async {
    final server = FakeServer([routine('독서', status: 'planned')]);
    await pump(tester, server);
    await tester.tap(check('독서'));
    await tester.pumpAndSettle();

    server.items = [routine('독서', status: 'done')];
    refetch(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(WellowChoice, '아직 안 했어요'));
    await tester.pumpAndSettle();
    expect(server.saved.single.$2, {'status': 'planned'});
    expect(find.text('0개 실천'), findsOneWidget);
  });

  testWidgets('등록한 루틴이 없으면 첫 루틴을 추가하라고 안내한다', (tester) async {
    var addCount = 0;
    await pump(tester, FakeServer([]), onAdd: () => addCount++);

    expect(find.text('아직 등록한 루틴이 없어요'), findsOneWidget);
    expect(find.text('0개 실천'), findsNothing);
    await tester.tap(find.text('첫 루틴 추가하기'));
    expect(addCount, 1);
  });

  testWidgets('오늘 할 루틴만 없으면 현황 대신 안내를 보여 준다', (tester) async {
    await pump(tester, FakeServer([routine('일기', group: 'off')]));
    expect(find.text('오늘 할 루틴이 없어요'), findsOneWidget);
    expect(find.text('오늘 안 하는 루틴 1개'), findsOneWidget);
    expect(find.text('아직 등록한 루틴이 없어요'), findsNothing);
  });

  testWidgets('불러오지 못하면 오류를 보여 주고 다시 시도할 수 있다', (tester) async {
    final server = FakeServer([routine('독서')])..fetchFailure = reply(null, 500, 'INTERNAL_ERROR');
    await pump(tester, server);
    expect(find.byType(ErrorView), findsOneWidget);

    server.fetchFailure = null;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('독서 10분'), findsOneWidget);
  });

  testWidgets('VoiceOver로 상태를 알고 결과를 고를 수 있으며, 누르는 영역이 충분하다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, FakeServer([routine('산책', status: 'partial')]), onAdd: () {});

    expect(
      tester.getSemantics(check('산책')),
      matchesSemantics(
        label: '산책 결과 고르기',
        value: '조금 했어요',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('루틴 추가'), findsOneWidget);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  test('화면에 쓰는 그림이 앱에 들어 있다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final asset in ['assets/icons/ic_add.svg', 'assets/icons/ic_check.svg']) {
      expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0), reason: asset);
    }
  });

  for (final size in const [Size(320, 568), Size(840, 700)]) {
    testWidgets('${size.width.toInt()}pt 화면에서 글자를 2배로 키워도 넘치지 않는다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final server = FakeServer([
        routine('열여섯 글자까지 쓴 긴 루틴 이름', status: 'partial'),
        routine('독서', label: '이번 주만 20분에서 줄였어요'),
        routine('일기', group: 'off'),
      ]);
      await pump(tester, server);
      expect(tester.takeException(), isNull);

      await tester.tap(check('열여섯 글자까지 쓴 긴 루틴 이름'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('나중에 다시 체크할게요'),
        200,
        scrollable: find
            .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
            .first,
      );
      await tester.tap(find.text('나중에 다시 체크할게요'));
      await tester.pumpAndSettle();
      expect(server.saved, hasLength(1));

      await pump(tester, FakeServer([]));
      expect(tester.takeException(), isNull);
    });
  }
}
