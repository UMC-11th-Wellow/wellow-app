import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';
import 'package:wellow_app/features/legal/data/legal_document.dart';

/// F7-10a·F7-10b 약관 전문. 동의 화면(F1-03)에서 약관 이름을 누르면 열린다.
class LegalDocumentScreen extends ConsumerWidget {
  const LegalDocumentScreen({required this.type, required this.onBack, super.key});

  /// 보여 줄 문서의 [LegalDocument.type].
  final String type;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(legalDocumentsProvider).whenData((documents) {
      for (final document in documents) {
        if (document.type == type && document.content != null) return document;
      }
      throw const ApiException(ApiException.invalidResponse);
    });
    return Scaffold(
      appBar: WellowHeader(onBack: onBack),
      body: switch (documents) {
        AsyncValue(:final value?) => _Document(document: value),
        AsyncValue(:final error?, isLoading: false) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(legalDocumentsProvider),
        ),
        _ => Center(
          child: CircularProgressIndicator(
            semanticsLabel: AppLocalizations.of(context).legalLoading,
          ),
        ),
      },
    );
  }
}

class _Document extends StatelessWidget {
  const _Document({required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    // 서버의 전문은 `## 제목`과 문단으로만 되어 있어 마크다운 패키지를 쓰지 않는다.
    final blocks = (document.content ?? '').trim().split(RegExp(r'\n\s*\n'));
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        WellowSpacing.s20,
        WellowSpacing.s8,
        WellowSpacing.s20,
        WellowSpacing.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(document.title, style: WellowTextStyles.t2)),
          if (document.isDraft)
            Padding(
              padding: const EdgeInsets.only(top: WellowSpacing.s8),
              child: Text(
                AppLocalizations.of(context).legalDraft,
                style: WellowTextStyles.b8.copyWith(color: WellowColors.primary),
              ),
            ),
          const SizedBox(height: WellowSpacing.s8),
          for (final block in blocks)
            if (block.startsWith('## '))
              Padding(
                padding: const EdgeInsets.only(top: WellowSpacing.s24),
                child: Semantics(
                  header: true,
                  child: Text(block.substring(3), style: WellowTextStyles.t6),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: WellowSpacing.s8),
                child: Text(
                  block,
                  style: WellowTextStyles.b7.copyWith(
                    color: WellowColors.onSurfaceContainerHighest,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
