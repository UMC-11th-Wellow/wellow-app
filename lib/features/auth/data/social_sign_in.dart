import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:wellow_app/core/config/app_config.dart';

enum SocialProvider { kakao, apple, google }

final socialSignInProvider = Provider<SocialSignIn>(
  (ref) => AppConfig.useMockApi ? const MockSocialSignIn() : SdkSocialSignIn(),
);

/// 소셜 계정으로 로그인하지 못했다. 앱의 로그인 토큰이 섞이지 않게 SDK의 오류 내용은 담지 않는다.
class SocialSignInException implements Exception {
  const SocialSignInException({this.isCancelled = false});

  /// 사용자가 로그인 창을 닫았는지.
  final bool isCancelled;
}

abstract interface class SocialSignIn {
  /// 로그인 창을 열고 `POST /v1/auth/social`에 보낼 값을 돌려준다.
  /// 실패하면 언제나 [SocialSignInException]을 던진다.
  Future<Map<String, Object?>> signIn(SocialProvider provider);
}

/// 가짜 서버로 실행할 때 로그인 창 없이 넘어간다.
class MockSocialSignIn implements SocialSignIn {
  const MockSocialSignIn();

  @override
  Future<Map<String, Object?>> signIn(SocialProvider provider) async => {'provider': provider.name};
}

/// 카카오, Apple, Google의 로그인 SDK를 쓴다.
class SdkSocialSignIn implements SocialSignIn {
  Future<String>? _googleNonce;
  Future<void>? _kakaoReady;

  @override
  Future<Map<String, Object?>> signIn(SocialProvider provider) async {
    try {
      return await switch (provider) {
        SocialProvider.kakao => _signInWithKakao(),
        SocialProvider.apple => _signInWithApple(),
        SocialProvider.google => _signInWithGoogle(),
      };
    } on SocialSignInException {
      rethrow;
    } on Exception catch (error) {
      throw SocialSignInException(isCancelled: isCancelledSignIn(error));
    }
  }

  Future<Map<String, Object?>> _signInWithKakao() async {
    if (AppConfig.kakaoNativeAppKey.isEmpty) throw const SocialSignInException();
    await (_kakaoReady ??= _initKakao().onError<Exception>((error, stackTrace) {
      // 다음에 누르면 다시 준비한다.
      _kakaoReady = null;
      Error.throwWithStackTrace(error, stackTrace);
    }));
    final token = await _kakaoToken();
    final name = await _kakaoName();
    // 서버에 한 번 보내고 나면 쓰지 않는다.
    await TokenManagerProvider.instance.manager.clear();
    return {'provider': 'kakao', 'accessToken': token.accessToken, 'suggestedName': ?name};
  }

  Future<void> _initKakao() async {
    await KakaoSdk.init(nativeAppKey: AppConfig.kakaoNativeAppKey);
    TokenManagerProvider.instance.manager = MemoryKakaoTokenManager();
  }

  Future<OAuthToken> _kakaoToken() async {
    if (await isKakaoTalkInstalled()) {
      try {
        return await UserApi.instance.loginWithKakaoTalk();
      } on Exception catch (error) {
        if (isCancelledSignIn(error)) rethrow;
        // 카카오톡은 있지만 로그인하지 않은 기기일 수 있어 카카오계정으로 이어서 로그인한다.
      }
    }
    return UserApi.instance.loginWithKakaoAccount();
  }

  /// 이름을 받지 못해도 로그인은 이어 간다.
  Future<String?> _kakaoName() async {
    try {
      final user = await UserApi.instance.me().timeout(const Duration(seconds: 5));
      return _nameOrNull(user.kakaoAccount?.profile?.nickname);
    } on Exception {
      return null;
    }
  }

  Future<Map<String, Object?>> _signInWithApple() async {
    final nonce = createNonce();
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: const [AppleIDAuthorizationScopes.fullName],
      // 서버는 원본을 받아 같은 방법으로 해시해 비교한다.
      nonce: sha256.convert(utf8.encode(nonce)).toString(),
    );
    final idToken = credential.identityToken;
    if (idToken == null) throw const SocialSignInException();
    // Apple은 처음 로그인할 때만 이름을 준다.
    final name = _nameOrNull('${credential.familyName ?? ''}${credential.givenName ?? ''}');
    return {
      'provider': 'apple',
      'idToken': idToken,
      'nonce': nonce,
      'authorizationCode': credential.authorizationCode,
      'suggestedName': ?name,
    };
  }

  Future<Map<String, Object?>> _signInWithGoogle() async {
    if (AppConfig.googleIosClientId.isEmpty) throw const SocialSignInException();
    final nonce = await (_googleNonce ??= _initGoogle().onError<Exception>((error, stackTrace) {
      _googleNonce = null;
      Error.throwWithStackTrace(error, stackTrace);
    }));
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) throw const SocialSignInException();
    return {'provider': 'google', 'idToken': idToken, 'nonce': nonce};
  }

  /// Google SDK는 앱을 켠 동안 한 번만 준비할 수 있어 nonce도 그동안 같은 값을 쓴다.
  Future<String> _initGoogle() async {
    final nonce = createNonce();
    await GoogleSignIn.instance.initialize(clientId: AppConfig.googleIosClientId, nonce: nonce);
    return nonce;
  }

  static String? _nameOrNull(String? name) {
    final trimmed = name?.trim() ?? '';
    // 서버는 100자까지만 받는다. 어차피 10자까지만 쓴다.
    return trimmed.isEmpty ? null : trimmed.characters.take(10).toString();
  }
}

/// 로그인 응답을 가로채 다시 쓰지 못하게 하는 임의의 값.
String createNonce() {
  final random = Random.secure();
  return base64Url.encode(List.generate(32, (_) => random.nextInt(256))).replaceAll('=', '');
}

/// 오류가 아니라 사용자가 로그인 창을 닫은 것인지.
bool isCancelledSignIn(Exception error) => switch (error) {
  SignInWithAppleAuthorizationException(code: AuthorizationErrorCode.canceled) => true,
  GoogleSignInException(code: GoogleSignInExceptionCode.canceled) => true,
  KakaoClientException(reason: ClientErrorCause.cancelled) => true,
  // 카카오 동의 화면에서 취소를 누른 경우.
  KakaoAuthException(error: AuthErrorCause.accessDenied) => true,
  PlatformException(code: 'CANCELED') => true,
  _ => false,
};

/// 카카오 SDK는 기본으로 토큰을 일반 설정 저장소에 남긴다. 기기에 남지 않게 메모리에만 둔다.
class MemoryKakaoTokenManager implements TokenManager {
  OAuthToken? _token;

  @override
  Future<OAuthToken?> getToken() async => _token;

  @override
  Future<void> setToken(OAuthToken token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
