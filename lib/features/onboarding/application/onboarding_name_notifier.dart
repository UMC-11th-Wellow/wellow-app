import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/features/auth/auth.dart';

/// 웰리가 부를 이름. 건너뛰면 소셜 계정 이름을 쓰고, 그것도 없으면 null이다.
/// 온보딩 동안만 기억한다. 서버 저장은 온보딩 API가 나오면 연결한다.
final onboardingNameProvider = NotifierProvider<OnboardingNameNotifier, String?>(
  OnboardingNameNotifier.new,
);

class OnboardingNameNotifier extends Notifier<String?> {
  static const maxLength = 10;

  /// 앞뒤 공백을 지우고 [maxLength]자까지 남긴 이름. 남는 글자가 없으면 null이다.
  /// iPhone은 글자를 조합하는 동안 입력칸의 글자 수 제한을 넘길 수 있어 여기서도 자른다.
  static String? normalize(String input) {
    final name = input.trim().characters.take(maxLength).toString().trimRight();
    return name.isEmpty ? null : name;
  }

  @override
  String? build() => null;

  void save(String input) => state = normalize(input);

  void skip() => state = normalize(ref.read(suggestedCallNameProvider) ?? '');
}
