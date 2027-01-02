import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';
import 'package:wellow_app/core/widgets/wellow_progress_bar.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_categories_notifier.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_routines_notifier.dart';
import 'package:wellow_app/features/onboarding/data/routine_catalog.dart';
import 'package:wellow_app/features/onboarding/data/routine_category.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_custom_routine_sheet.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_routine_tile.dart';
import 'package:wellow_app/features/onboarding/presentation/routine_category_label.dart';

/// F1-07 루틴 고르기. 고른 영역의 추천 루틴이나 직접 쓴 루틴을 합쳐 2개까지 고른다.
class OnboardingRoutineScreen extends ConsumerWidget {
  const OnboardingRoutineScreen({required this.onBack, required this.onNext, super.key});

  final VoidCallback onBack;
  final VoidCallback onNext;

  static const _maxCount = OnboardingRoutinesNotifier.maxCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(onboardingRoutinesProvider);
    final notifier = ref.read(onboardingRoutinesProvider.notifier);
    final custom = selected.whereType<OnboardingCustomRoutine>().toList();

    return Scaffold(
      appBar: WellowHeader(onBack: onBack),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(WellowSpacing.s20, WellowSpacing.s4, WellowSpacing.s20, 0),
            child: WellowProgressBar(value: 2 / 3),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                WellowSpacing.s20,
                WellowSpacing.s20,
                WellowSpacing.s20,
                WellowSpacing.s16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(l10n.onboardingRoutineTitle, style: WellowTextStyles.t3),
                  ),
                  const SizedBox(height: WellowSpacing.s8),
                  Text(
                    l10n.onboardingRoutineSubtitle(_maxCount),
                    style: WellowTextStyles.b8.copyWith(
                      color: WellowColors.onSurfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(height: WellowSpacing.s24),
                  const _Catalog(),
                  if (custom.isNotEmpty) ...[
                    const SizedBox(height: WellowSpacing.s32),
                    _SectionTitle(l10n.onboardingRoutineCustomSection),
                    for (final routine in custom) ...[
                      SizedBox(
                        height: routine == custom.first ? WellowSpacing.s12 : WellowSpacing.s8,
                      ),
                      OnboardingCustomRoutineTile(
                        name: routine.name,
                        onRemove: () => notifier.removeCustom(routine),
                      ),
                    ],
                  ],
                  // 다 고르면 더 추가할 수 없으므로 숨긴다(F1-07b).
                  if (selected.length < _maxCount) ...[
                    const SizedBox(height: WellowSpacing.s32),
                    _AddCustomButton(
                      onTap: () async {
                        final name = await showOnboardingCustomRoutineSheet(context);
                        if (name != null) notifier.addCustom(name);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: WellowBottomAction(
        child: WellowButton(
          label: l10n.onboardingRoutineNext(selected.length, _maxCount),
          onPressed: selected.isEmpty ? null : onNext,
        ),
      ),
    );
  }
}

/// 고른 영역마다 추천 루틴을 보여 준다. 불러오지 못해도 직접 추가는 할 수 있게 여기만 바뀐다.
class _Catalog extends ConsumerWidget {
  const _Catalog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(onboardingCategoriesProvider);
    final selected = [
      for (final item in ref.watch(onboardingRoutinesProvider))
        if (item is OnboardingCatalogRoutine) item.routine,
    ];
    return switch (ref.watch(routineCatalogProvider)) {
      AsyncValue(:final value?) => _CategorySections(sections: _sections(categories, value)),
      AsyncValue(:final error?, isLoading: false) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WellowSpacing.s32,
        children: [
          // 고른 뒤 돌아왔을 때 불러오지 못해도, 고른 루틴은 보고 해제할 수 있어야 한다.
          if (selected.isNotEmpty) _CategorySections(sections: _sections(categories, selected)),
          ErrorView.inline(error: error, onRetry: () => ref.invalidate(routineCatalogProvider)),
        ],
      ),
      _ => Padding(
        padding: const EdgeInsets.all(WellowSpacing.s32),
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: l10n.onboardingRoutineLoading),
        ),
      ),
    };
  }

  static List<(RoutineCategory, List<CatalogRoutine>)> _sections(
    Set<RoutineCategory> categories,
    List<CatalogRoutine> routines,
  ) => [
    for (final category in RoutineCategory.values)
      if (categories.contains(category))
        if (routines.where((routine) => routine.category == category).toList() case final inCategory
            when inCategory.isNotEmpty)
          (category, inCategory),
  ];
}

class _CategorySections extends ConsumerWidget {
  const _CategorySections({required this.sections});

  final List<(RoutineCategory, List<CatalogRoutine>)> sections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (sections.isEmpty) return Text(l10n.onboardingRoutineEmpty, style: WellowTextStyles.b7);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WellowSpacing.s32,
      children: [
        for (final (category, routines) in sections)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionTitle(routineCategoryLabel(l10n, category)),
              const SizedBox(height: WellowSpacing.s12),
              _RoutineGrid(routines: routines),
            ],
          ),
      ],
    );
  }
}

class _RoutineGrid extends ConsumerWidget {
  const _RoutineGrid({required this.routines});

  final List<CatalogRoutine> routines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(onboardingRoutinesProvider);
    final selectedCodes = {
      for (final item in selected)
        if (item is OnboardingCatalogRoutine) item.routine.code,
    };
    final isFull = selected.length >= OnboardingRoutinesNotifier.maxCount;

    return Column(
      spacing: WellowSpacing.s8,
      children: [
        for (var i = 0; i < routines.length; i += 2)
          // 글자를 키워 한쪽만 두 줄이 되어도 높이를 맞춘다.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: WellowSpacing.s8,
              children: [
                for (final routine in [routines[i], routines.elementAtOrNull(i + 1)])
                  Expanded(
                    child: routine == null
                        ? const SizedBox.shrink()
                        : OnboardingRoutineTile(
                            code: routine.code,
                            name: routine.name,
                            isSelected: selectedCodes.contains(routine.code),
                            onTap: isFull && !selectedCodes.contains(routine.code)
                                ? null
                                : () =>
                                      ref.read(onboardingRoutinesProvider.notifier).toggle(routine),
                          ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(text, style: WellowTextStyles.t7));
}

class _AddCustomButton extends StatelessWidget {
  const _AddCustomButton({required this.onTap});

  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    final style = WellowTextStyles.t7.copyWith(color: WellowColors.surfaceContainerHighest);
    return Semantics(
      button: true,
      child: Material(
        color: WellowColors.surfaceLow,
        borderRadius: _radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WellowSpacing.s16,
                vertical: WellowSpacing.s12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: WellowSpacing.s8,
                children: [
                  ExcludeSemantics(child: Text('＋', style: style)),
                  Flexible(
                    child: Text(AppLocalizations.of(context).onboardingRoutineCustom, style: style),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
