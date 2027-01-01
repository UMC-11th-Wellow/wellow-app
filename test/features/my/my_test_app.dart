import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_theme.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/features/my/data/my_repository.dart';
import 'package:wellow_app/features/my/my.dart';

/// MY 화면 테스트용 앱. 가짜 저장소를 넣고 [initialLocation]에서 시작한다.
Widget myTestApp(MyRepository repository, {String initialLocation = MyScreen.path}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: MyScreen.path, builder: (context, state) => const MyScreen()),
      GoRoute(path: CallNameScreen.path, builder: (context, state) => const CallNameScreen()),
    ],
  );
  return ProviderScope(
    // 오류 화면을 확인하려고 자동 재시도를 끈다.
    retry: (retryCount, error) => null,
    overrides: [myRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(
      theme: wellowTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}
