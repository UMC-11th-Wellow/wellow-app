import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';
import 'package:wellow_app/core/widgets/wellow_progress_bar.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_categories_notifier.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_category_tile.dart';

/// F1-06 영역 고르기. 챙기고 싶은 영역을 1~2개 고른다.
class OnboardingCategoryScreen extends ConsumerWidget {
  const OnboardingCategoryScreen({required this.onBack, required this.onNext, super.key});

  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(onboardingCategoriesProvider);

    return Scaffold(
      appBar: WellowHeader(onBack: onBack),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(WellowSpacing.s20, WellowSpacing.s4, WellowSpacing.s20, 0),
            child: WellowProgressBar(value: 0.5),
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
                    child: Text(l10n.onboardingCategoryTitle, style: WellowTextStyles.t3),
                  ),
                  const SizedBox(height: WellowSpacing.s8),
                  Text(
                    l10n.onboardingCategorySubtitle,
                    style: WellowTextStyles.b7.copyWith(color: WellowColors.onSurfaceContainerHigh),
                  ),
                  const SizedBox(height: WellowSpacing.s24),
                  _CategoryGrid(
                    selected: selected,
                    onToggle: ref.read(onboardingCategoriesProvider.notifier).toggle,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: WellowBottomAction(
        child: WellowButton(label: l10n.commonNext, onPressed: selected.isEmpty ? null : onNext),
      ),
    );
  }
}

/// 두 칸씩 놓은 영역 타일.
class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.selected, required this.onToggle});

  final Set<RoutineCategory> selected;
  final ValueChanged<RoutineCategory> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFull = selected.length >= OnboardingCategoriesNotifier.maxCount;

    Widget tile(RoutineCategory category) {
      final isSelected = selected.contains(category);
      final (label, iconAsset) = switch (category) {
        RoutineCategory.body => (l10n.onboardingCategoryBody, 'ic_category_body'),
        RoutineCategory.mind => (l10n.onboardingCategoryMind, 'ic_category_mind'),
        RoutineCategory.sleep => (l10n.onboardingCategorySleep, 'ic_category_sleep'),
        RoutineCategory.relationship => (
          l10n.onboardingCategoryRelationship,
          'ic_category_relationship',
        ),
        RoutineCategory.hobby => (l10n.onboardingCategoryHobby, 'ic_category_hobby'),
        RoutineCategory.space => (l10n.onboardingCategorySpace, 'ic_category_space'),
      };
      return Expanded(
        child: OnboardingCategoryTile(
          label: label,
          iconAsset: 'assets/icons/$iconAsset.svg',
          isSelected: isSelected,
          onTap: isFull && !isSelected ? null : () => onToggle(category),
        ),
      );
    }

    const categories = RoutineCategory.values;
    return Column(
      spacing: WellowSpacing.s8,
      children: [
        for (var i = 0; i < categories.length; i += 2)
          Row(spacing: WellowSpacing.s8, children: [tile(categories[i]), tile(categories[i + 1])]),
      ],
    );
  }
}
