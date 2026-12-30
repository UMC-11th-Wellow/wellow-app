import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/features/onboarding/data/routine_category.dart';

String routineCategoryLabel(AppLocalizations l10n, RoutineCategory category) => switch (category) {
  RoutineCategory.body => l10n.onboardingCategoryBody,
  RoutineCategory.mind => l10n.onboardingCategoryMind,
  RoutineCategory.sleep => l10n.onboardingCategorySleep,
  RoutineCategory.relationship => l10n.onboardingCategoryRelationship,
  RoutineCategory.hobby => l10n.onboardingCategoryHobby,
  RoutineCategory.space => l10n.onboardingCategorySpace,
};
