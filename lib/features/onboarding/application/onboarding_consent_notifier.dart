import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/legal/legal.dart';

/// 가입할 때 동의받는 문서. 필수 문서와 마케팅 정보 수신만 Figma F1-03 순서로 준다.
/// 음성 처리·메모리 저장·캘린더 읽기는 쓰는 기능에서 따로 동의받는다.
final onboardingConsentDocumentsProvider = Provider.autoDispose<AsyncValue<List<LegalDocument>>>(
  (ref) => ref.watch(legalDocumentsProvider).whenData((documents) {
    const order = ['age_19_plus', 'terms', 'privacy'];
    final required = documents.where((document) => document.isRequired).toList();
    // 필수 문서 없이 넘어가면 동의하지 않은 채로 가입하게 된다.
    if (required.isEmpty) throw const ApiException(ApiException.invalidResponse);
    return [
      for (final type in order) ...required.where((document) => document.type == type),
      // 앱이 모르는 필수 문서가 늘어도 동의받는다.
      ...required.where((document) => !order.contains(document.type)),
      ...documents.where((document) => document.type == 'marketing_push' && !document.isRequired),
    ];
  }),
);

/// 동의한 문서의 [LegalDocument.type]. 문서를 다시 불러오면 처음부터 다시 고른다.
final onboardingConsentProvider =
    NotifierProvider.autoDispose<OnboardingConsentNotifier, Set<String>>(
      OnboardingConsentNotifier.new,
    );

class OnboardingConsentNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(legalDocumentsProvider);
    return const {};
  }

  void toggle(String type) =>
      state = state.contains(type) ? ({...state}..remove(type)) : {...state, type};

  void select(Iterable<String> types) => state = types.toSet();
}

/// 고른 동의를 서버에 저장한다. 값은 저장하는 중인지다.
final onboardingConsentSaveProvider =
    NotifierProvider.autoDispose<OnboardingConsentSaveNotifier, bool>(
      OnboardingConsentSaveNotifier.new,
    );

class OnboardingConsentSaveNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// 화면에 보여 준 [documents]의 동의 여부를 저장한다. 실패하면 `ApiException`을 던진다.
  /// 그사이 문서가 바뀌었으면 새 문서를 다시 불러온다.
  Future<void> save(List<LegalDocument> documents) async {
    if (state) return;
    final agreed = ref.read(onboardingConsentProvider);
    state = true;
    try {
      await ref
          .read(apiClientProvider)
          .put(
            '/me/consents',
            body: {
              'items': [
                for (final document in documents)
                  {
                    'consentType': document.type,
                    'granted': agreed.contains(document.type),
                    if (agreed.contains(document.type)) 'documentVersion': document.version,
                  },
              ],
            },
          );
    } on ApiException catch (error) {
      if (error.code == 'CONSENT_VERSION_NOT_SUPPORTED' && ref.mounted) {
        ref.invalidate(legalDocumentsProvider);
      }
      rethrow;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
