import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/auth_token_store.dart';
import 'package:wellow_app/features/auth/data/login_result.dart';
import 'package:wellow_app/features/auth/data/social_sign_in.dart';

/// 마지막 로그인에서 받은 소셜 계정 이름. 서버는 저장하지 않으므로 온보딩 동안 앱이 기억한다.
final suggestedCallNameProvider = NotifierProvider<SuggestedCallNameNotifier, String?>(
  SuggestedCallNameNotifier.new,
);

class SuggestedCallNameNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void save(String? name) => state = name;
}

/// 로그인하는 중인 제공자. 로그인하고 있지 않으면 null이다.
final loginProvider = NotifierProvider.autoDispose<LoginNotifier, SocialProvider?>(
  LoginNotifier.new,
);

class LoginNotifier extends Notifier<SocialProvider?> {
  @override
  SocialProvider? build() => null;

  /// 실패하면 `SocialSignInException`이나 `ApiException`을 던진다.
  Future<LoginResult> login(SocialProvider provider) async {
    // 로그인 창이 떠 있는 동안 화면이 사라져도 끝까지 저장할 수 있게 미리 읽는다.
    final store = ref.read(authTokenStoreProvider);
    final suggestedCallName = ref.read(suggestedCallNameProvider.notifier);
    final socialSignIn = ref.read(socialSignInProvider);
    state = provider;
    try {
      final credential = await socialSignIn.signIn(provider);
      final result = LoginResult.fromJson(
        await ref.read(apiClientProvider).post('/auth/social', body: credential),
      );
      await store.save(result.tokens);
      suggestedCallName.save(result.suggestedCallName);
      // 다른 계정으로 로그인했을 수 있으므로, 앞 계정으로 불러온 데이터를 다시 불러오게 한다.
      if (ref.mounted) ref.invalidate(apiClientProvider);
      return result;
    } finally {
      if (ref.mounted) state = null;
    }
  }
}
