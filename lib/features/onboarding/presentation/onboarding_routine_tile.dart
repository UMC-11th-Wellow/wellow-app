import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

const double _minHeight = 56;
const _radius = BorderRadius.all(Radius.circular(10));
const _selectedShape = RoundedRectangleBorder(
  borderRadius: _radius,
  side: BorderSide(color: WellowColors.primary, width: 1.5),
);

/// F1-07의 추천 루틴 타일. [onTap]이 null이면 더 고를 수 없다(모양은 Figma F1-07b처럼 그대로).
class OnboardingRoutineTile extends StatelessWidget {
  const OnboardingRoutineTile({
    required this.code,
    required this.name,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  /// 서버의 `catalogCode`.
  final String code;
  final String name;
  final bool isSelected;
  final VoidCallback? onTap;

  /// 서버의 `catalogCode`(API 명세 2.4.1)마다 쓰는 아이콘 파일 이름. 모르는 코드면 아이콘 없이 보인다.
  @visibleForTesting
  static const icons = {
    'body_walk': 'walk',
    'body_stretch': 'stretching',
    'body_water': 'water',
    'body_supplement': 'supplement',
    'mind_meditation': 'meditation',
    'mind_breath': 'breathing',
    'mind_journal': 'diary',
    'mind_tea': 'tea',
    'sleep_dim_lights': 'dim_light',
    'sleep_no_phone': 'phone_down',
    'sleep_warm_wash': 'warm_shower',
    'sleep_prepare_bed': 'bed_ready',
    'rel_family': 'family_call',
    'rel_friend': 'friend_greeting',
    'rel_thanks': 'gratitude',
    'rel_compliment': 'compliment',
    'hobby_reading': 'reading',
    'hobby_music': 'music',
    'hobby_movie': 'movie',
    'hobby_drawing': 'drawing',
    'space_ventilate': 'ventilation',
    'space_desk': 'desk_tidy',
    'space_bedding': 'bedding_tidy',
    'space_plant': 'plant_care',
  };

  @override
  Widget build(BuildContext context) {
    final icon = icons[code];
    return Semantics(
      checked: isSelected,
      enabled: onTap != null,
      child: Material(
        color: isSelected ? WellowColors.primaryLow : WellowColors.surfaceLow,
        shape: isSelected ? _selectedShape : const RoundedRectangleBorder(borderRadius: _radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.all(WellowSpacing.s8),
              child: Row(
                spacing: WellowSpacing.s8,
                children: [
                  if (icon != null)
                    SvgPicture.asset('assets/icons/ic_routine_$icon.svg', width: 24, height: 24),
                  Expanded(
                    child: Text(
                      name,
                      style: WellowTextStyles.t7.copyWith(
                        color: isSelected
                            ? WellowColors.primary
                            : WellowColors.surfaceContainerHighest,
                      ),
                    ),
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

/// F1-07b의 직접 추가한 루틴. `×`를 누르면 지운다.
class OnboardingCustomRoutineTile extends StatelessWidget {
  const OnboardingCustomRoutineTile({required this.name, required this.onRemove, super.key});

  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WellowColors.primaryLow,
      shape: _selectedShape,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            WellowSpacing.s16,
            WellowSpacing.s4,
            WellowSpacing.s4,
            WellowSpacing.s4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(name, style: WellowTextStyles.t7.copyWith(color: WellowColors.primary)),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: AppLocalizations.of(context).onboardingRoutineCustomRemove(name),
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                icon: SvgPicture.asset(
                  'assets/icons/ic_close.svg',
                  width: 24,
                  height: 24,
                  colorFilter: const ColorFilter.mode(WellowColors.primary, BlendMode.srcIn),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
