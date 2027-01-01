import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/app/wellow_app.dart';
import 'package:wellow_app/core/config/app_config.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

Future<void> main() async {
  AppConfig.check();
  // 글꼴 라이선스(OFL)는 앱에 함께 넣어야 한다.
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Pretendard'], text);
  });
  await _loadLogo();
  runApp(const ProviderScope(retry: retryTemporary, child: WellowApp()));
}

/// 스플래시 로고를 미리 읽는다. 화면을 먼저 그리면 로고 없는 흰 화면이 잠깐 보인다.
/// 그동안은 로고가 있는 iPhone 시작 화면이 그대로 보인다.
Future<void> _loadLogo() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final loaded = Completer<void>();
  void finish() {
    if (!loaded.isCompleted) loaded.complete();
  }

  OnboardingSplashScreen.logo
      .resolve(
        ImageConfiguration(
          bundle: rootBundle,
          devicePixelRatio: binding.platformDispatcher.implicitView?.devicePixelRatio,
        ),
      )
      // 읽지 못해도 앱은 열려야 한다.
      .addListener(ImageStreamListener((_, _) => finish(), onError: (_, _) => finish()));
  return loaded.future;
}
