import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';

/// 지금 시행 중인 약관·동의 문서 하나.
class LegalDocument {
  const LegalDocument({
    required this.type,
    required this.version,
    required this.title,
    required this.isRequired,
    this.content,
  });

  factory LegalDocument.fromJson(Object? json) {
    if (json case {
      'consentType': final String type,
      'version': final String version,
      'title': final String title,
      'required': final bool isRequired,
      'content': final String? content,
    }) {
      return LegalDocument(
        type: type,
        version: version,
        title: title,
        isRequired: isRequired,
        content: content,
      );
    }
    throw const ApiException(ApiException.invalidResponse);
  }

  /// 서버의 `consentType`. 예: `terms`, `privacy`.
  final String type;

  /// 동의를 저장할 때 보여 준 문서의 버전으로 함께 보낸다.
  final String version;
  final String title;

  /// 가입할 때 꼭 동의해야 하는지.
  final bool isRequired;

  /// 앱에서 보여 줄 전문(마크다운). 아직 전문이 없는 문서는 null이다.
  final String? content;

  /// 아직 확정하지 않은 검토용 문서인지. 서버는 버전 끝에 `-draft`를 붙인다.
  bool get isDraft => version.endsWith('-draft');
}

final legalDocumentsProvider = FutureProvider.autoDispose<List<LegalDocument>>((ref) async {
  final result = await ref.watch(apiClientProvider).get('/legal/documents');
  if (result case {'items': final List<Object?> items}) {
    return [for (final item in items) LegalDocument.fromJson(item)];
  }
  throw const ApiException(ApiException.invalidResponse);
});
