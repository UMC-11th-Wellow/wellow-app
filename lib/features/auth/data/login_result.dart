import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/network/auth_token_store.dart';

/// `POST /v1/auth/social`의 응답 가운데 앱이 쓰는 값.
class LoginResult {
  const LoginResult({
    required this.userId,
    required this.tokens,
    required this.requiresConsents,
    required this.isOnboarded,
    required this.suggestedCallName,
  });

  factory LoginResult.fromJson(Object? json) {
    final tokens = AuthTokens.tryParse(json);
    if (tokens != null) {
      if (json case {
        'requiresConsents': final bool requiresConsents,
        'suggestedCallName': final String? suggestedCallName,
        'user': {
          'id': final String userId,
          'onboardingCompletedAt': final String? onboardingCompletedAt,
        },
      }) {
        return LoginResult(
          userId: userId,
          tokens: tokens,
          requiresConsents: requiresConsents,
          isOnboarded: onboardingCompletedAt != null,
          suggestedCallName: suggestedCallName,
        );
      }
    }
    throw const ApiException(ApiException.invalidResponse);
  }

  final String userId;

  final AuthTokens tokens;

  /// 필수 약관에 동의받아야 하는지.
  final bool requiresConsents;

  final bool isOnboarded;

  /// 소셜 계정 이름. 이름 입력을 건너뛰면 웰리가 부를 이름이 된다.
  final String? suggestedCallName;
}
