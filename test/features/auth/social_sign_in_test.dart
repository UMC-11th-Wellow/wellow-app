import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:wellow_app/features/auth/data/social_sign_in.dart';

void main() {
  test('사용자가 로그인 창을 닫은 것과 실패한 것을 구분한다', () {
    for (final error in <Exception>[
      const SignInWithAppleAuthorizationException(
        code: AuthorizationErrorCode.canceled,
        message: '',
      ),
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      KakaoClientException(ClientErrorCause.cancelled, ''),
      PlatformException(code: 'CANCELED'),
    ]) {
      expect(isCancelledSignIn(error), isTrue, reason: '$error');
    }
    for (final error in <Exception>[
      const SignInWithAppleAuthorizationException(code: AuthorizationErrorCode.failed, message: ''),
      const GoogleSignInException(code: GoogleSignInExceptionCode.interrupted),
      PlatformException(code: 'Error'),
    ]) {
      expect(isCancelledSignIn(error), isFalse, reason: '$error');
    }
  });

  test('앱 키가 없으면 로그인 창을 열지 않고 실패로 알린다', () async {
    for (final provider in [SocialProvider.kakao, SocialProvider.google]) {
      await expectLater(
        SdkSocialSignIn().signIn(provider),
        throwsA(isA<SocialSignInException>().having((e) => e.isCancelled, 'isCancelled', isFalse)),
      );
    }
  });

  test('nonce는 부를 때마다 다르고 서버가 받는 길이를 넘지 않는다', () {
    final nonces = {for (var i = 0; i < 20; i++) createNonce()};
    expect(nonces, hasLength(20));
    expect(nonces.every((nonce) => nonce.length >= 32 && nonce.length <= 256), isTrue);
  });
}
