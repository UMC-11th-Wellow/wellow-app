import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/legal/legal.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_consent_notifier.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_consent_row.dart';

/// F1-03 약관·데이터 동의. 로고 화면 위에 동의 시트가 올라와 있다.
class OnboardingConsentScreen extends ConsumerWidget {
  const OnboardingConsentScreen({
    required this.onBack,
    required this.onOpenDocument,
    required this.onDone,
    super.key,
  });

  /// 시트 바깥을 누르면 불린다.
  final VoidCallback onBack;

  /// 약관 전문을 열 때 [LegalDocument.type]과 함께 불린다.
  final ValueChanged<String> onOpenDocument;

  /// 동의를 저장했을 때 불린다.
  final VoidCallback onDone;

  // 다른 시트(Material 기본값)와 같은 최대 너비.
  static const double _maxSheetWidth = 640;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaving = ref.watch(onboardingConsentSaveProvider);
    final size = MediaQuery.sizeOf(context);
    final topPadding = MediaQuery.paddingOf(context).top;
    return PopScope(
      canPop: !isSaving,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned(
              top: topPadding,
              left: 0,
              right: 0,
              // Figma `body`: 상태 표시줄 아래 높이 282의 가운데에 로고가 있다.
              height: 282,
              child: Center(
                child: SvgPicture.asset(
                  'assets/images/img_logo_vertical.svg',
                  width: 190,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                button: true,
                label: AppLocalizations.of(context).commonClose,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: isSaving ? null : onBack,
                  // Figma `dim`: 검정 45%
                  child: ColoredBox(color: WellowColors.labelStrong.withValues(alpha: 0.45)),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _maxSheetWidth,
                  maxHeight: size.height - topPadding - WellowSpacing.s24,
                ),
                child: _Sheet(onOpenDocument: onOpenDocument, onDone: onDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sheet extends ConsumerStatefulWidget {
  const _Sheet({required this.onOpenDocument, required this.onDone});

  final ValueChanged<String> onOpenDocument;
  final VoidCallback onDone;

  @override
  ConsumerState<_Sheet> createState() => _SheetState();
}

class _SheetState extends ConsumerState<_Sheet> {
  /// 저장하지 못한 이유. 스낵바는 시트의 버튼을 가려 다시 누를 수 없어서 버튼 위에 보여 준다.
  Object? _saveError;

  Future<void> _save(List<LegalDocument> documents) async {
    // 버튼이 꺼지기 전에 두 번 눌리면 저장이 끝나지 않았는데 넘어갈 수 있다.
    if (ref.read(onboardingConsentSaveProvider)) return;
    setState(() => _saveError = null);
    try {
      await ref.read(onboardingConsentSaveProvider.notifier).save(documents);
      if (mounted) widget.onDone();
    } on ApiException catch (error) {
      if (mounted) setState(() => _saveError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saveError = _saveError;
    final state = ref.watch(onboardingConsentDocumentsProvider);
    // 문서가 바뀌어 다시 불러오는 동안에는 옛 문서에 동의하지 않게 한다.
    final documents = state.isLoading ? null : state.value;
    final agreed = ref.watch(onboardingConsentProvider);
    final isSaving = ref.watch(onboardingConsentSaveProvider);
    final canSave =
        documents != null &&
        !isSaving &&
        documents.every((document) => !document.isRequired || agreed.contains(document.type));

    return Material(
      color: WellowColors.surface,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          WellowSpacing.s20,
          WellowSpacing.s12,
          WellowSpacing.s20,
          math.max(MediaQuery.viewPaddingOf(context).bottom, WellowSpacing.s16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WellowColors.onSurfaceContainerMid,
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                ),
                child: SizedBox(width: 36, height: 4),
              ),
            ),
            const SizedBox(height: WellowSpacing.s8),
            Flexible(
              child: SingleChildScrollView(
                child: IgnorePointer(
                  ignoring: isSaving,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TitleRow(documents: documents ?? const [], agreed: agreed),
                      const SizedBox(height: WellowSpacing.s12),
                      if (documents != null)
                        _Documents(
                          documents: documents,
                          agreed: agreed,
                          onOpenDocument: widget.onOpenDocument,
                        )
                      else
                        SizedBox(
                          // 문서 네 줄이 나올 자리만큼 비워 시트 높이가 크게 바뀌지 않게 한다.
                          height: 254,
                          child: switch (state) {
                            AsyncValue(:final error?, isLoading: false) => ErrorView.inline(
                              error: error,
                              onRetry: () => ref.invalidate(legalDocumentsProvider),
                            ),
                            _ => Center(
                              child: CircularProgressIndicator(semanticsLabel: l10n.legalLoading),
                            ),
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (saveError != null)
              Padding(
                padding: const EdgeInsets.only(top: WellowSpacing.s8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    errorMessage(l10n, saveError),
                    style: WellowTextStyles.b8.copyWith(color: WellowColors.pointRed),
                  ),
                ),
              ),
            const SizedBox(height: WellowSpacing.s16),
            WellowButton(
              label: isSaving ? l10n.onboardingSettingSaving : l10n.onboardingConsentSubmit,
              variant: canSave ? WellowButtonVariant.primary : WellowButtonVariant.muted,
              onPressed: canSave ? () => _save(documents) : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// 제목과 "필수만 동의"·"필수 동의 해제" 버튼. 모두 동의했으면 버튼이 없다.
class _TitleRow extends ConsumerWidget {
  const _TitleRow({required this.documents, required this.agreed});

  final List<LegalDocument> documents;
  final Set<String> agreed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final required = {
      for (final document in documents)
        if (document.isRequired) document.type,
    };
    final isRequiredOnly = agreed.length == required.length && agreed.containsAll(required);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(l10n.onboardingConsentTitle, style: WellowTextStyles.t4),
            ),
          ),
          if (agreed.length < documents.length)
            Semantics(
              button: true,
              child: InkWell(
                onTap: () => ref
                    .read(onboardingConsentProvider.notifier)
                    .select(isRequiredOnly ? const {} : required),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s8),
                  alignment: Alignment.center,
                  child: Text(
                    isRequiredOnly
                        ? l10n.onboardingConsentRequiredClear
                        : l10n.onboardingConsentRequiredOnly,
                    style: WellowTextStyles.t8.copyWith(color: WellowColors.primary),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Documents extends ConsumerWidget {
  const _Documents({required this.documents, required this.agreed, required this.onOpenDocument});

  final List<LegalDocument> documents;
  final Set<String> agreed;
  final ValueChanged<String> onOpenDocument;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(onboardingConsentProvider.notifier);
    final isAll = agreed.length == documents.length;
    Widget row(LegalDocument document) => OnboardingConsentRow(
      title: document.title,
      isRequired: document.isRequired,
      isAgreed: agreed.contains(document.type),
      onToggle: () => notifier.toggle(document.type),
      onOpen: document.content == null ? null : () => onOpenDocument(document.type),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnboardingConsentAllRow(
          isAgreed: isAll,
          isHighlighted: documents.every(
            (document) => !document.isRequired || agreed.contains(document.type),
          ),
          onTap: () =>
              notifier.select(isAll ? const {} : documents.map((document) => document.type)),
        ),
        const SizedBox(height: WellowSpacing.s12),
        for (final document in documents)
          if (document.isRequired) row(document),
        const SizedBox(height: WellowSpacing.s8),
        for (final document in documents)
          if (!document.isRequired) row(document),
      ],
    );
  }
}
