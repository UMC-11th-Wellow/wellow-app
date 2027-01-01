/// 한글이 받침으로 끝나는지. 은/는, 을/를을 고를 때 쓴다.
/// 영어나 이모지처럼 한글이 아닌 글자로 끝나면 알 수 없으므로 null을 준다.
bool? endsWithFinalConsonant(String text) {
  if (text.isEmpty) return null;
  final code = text.codeUnitAt(text.length - 1);
  if (code < 0xAC00 || code > 0xD7A3) return null;
  return (code - 0xAC00) % 28 != 0;
}
