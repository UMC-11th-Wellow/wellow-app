import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_souvenir.dart';

void main() {
  test('기념품 그림 4개가 모두 앱에 들어 있다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final kind in WellowSouvenirKind.values) {
      final data = await rootBundle.load(kind.asset);
      expect(data.lengthInBytes, greaterThan(0), reason: kind.name);
    }
  });

  testWidgets('64 원이고 VoiceOver는 기념품 이름을 읽는다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(child: WellowSouvenir(kind: WellowSouvenirKind.warmTeacup)),
        ),
      ),
    );
    expect(tester.getSize(find.byType(WellowSouvenir)), const Size(64, 64));
    expect(find.bySemanticsLabel('따뜻한 찻잔'), findsOneWidget);
  });

  testWidgets('화면에 맞춰 크기를 바꾸면 그림도 같은 비율로 커진다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Center(child: WellowSouvenir(kind: WellowSouvenirKind.warmTeacup, size: 72)),
        ),
      ),
    );
    expect(tester.getSize(find.byType(WellowSouvenir)), const Size(72, 72));
    expect(tester.getSize(find.byType(SvgPicture)), const Size(45, 45));
  });
}
