import 'package:flutter_test/flutter_test.dart';
import 'package:wellow_app/core/l10n/final_consonant.dart';

void main() {
  test('한글이 받침으로 끝나는지 알려 준다', () {
    expect(endsWithFinalConsonant('명상'), isTrue);
    expect(endsWithFinalConsonant('독서'), isFalse);
  });

  test('한글로 끝나지 않으면 알 수 없다', () {
    for (final text in ['', 'yoga', '산책 🚶', '10']) {
      expect(endsWithFinalConsonant(text), isNull, reason: text);
    }
  });
}
