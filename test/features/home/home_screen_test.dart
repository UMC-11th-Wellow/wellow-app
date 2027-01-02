import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/app/wellow_app.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

void main() {
  // iPhone SE부터 펼친 iPhone Duo까지, 좁은 화면과 넓은 화면 모두 확인한다.
  for (final size in const [Size(320, 568), Size(840, 700)]) {
    testWidgets('로그인한 채로 앱을 켜면 ${size.width.toInt()}pt 화면에 첫 화면이 넘치지 않고 나온다', (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'authTokens': '{"accessToken":"a","refreshToken":"r"}',
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(const ProviderScope(child: WellowApp()));
      await tester.pump(OnboardingSplashScreen.duration);
      await tester.pumpAndSettle();

      expect(find.text('웰로우'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
