import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/app/wellow_app.dart';
import 'package:wellow_app/core/config/app_config.dart';
import 'package:wellow_app/core/network/api_exception.dart';

void main() {
  AppConfig.check();
  // 글꼴 라이선스(OFL)는 앱에 함께 넣어야 한다.
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Pretendard'], text);
  });
  runApp(const ProviderScope(retry: retryTemporary, child: WellowApp()));
}
