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
    required this.name,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final String name;
  final bool isSelected;
  final VoidCallback? onTap;

  /// 서버가 `catalogCode`를 아직 정하지 않아 이름으로 찾는다. 정해지면 코드로 바꾼다.
  @visibleForTesting
  static const icons = {
    '산책': 'walk',
    '스트레칭': 'stretching',
    '물 마시기': 'water',
    '영양제': 'supplement',
    '명상': 'meditation',
    '호흡': 'breathing',
    '일기 쓰기': 'diary',
    '차 한 잔': 'tea',
    '조명 낮추기': 'dim_light',
    '폰 내려놓기': 'phone_down',
    '따뜻한 샤워': 'warm_shower',
    '잠자리 준비': 'bed_ready',
    '가족 연락': 'family_call',
    '친구 안부': 'friend_greeting',
    '감사 전하기': 'gratitude',
    '칭찬 한마디': 'compliment',
    '책 읽기': 'reading',
    '음악 듣기': 'music',
    '영화 보기': 'movie',
    '그림 그리기': 'drawing',
    '환기': 'ventilation',
    '책상 정리': 'desk_tidy',
    '침구 정리': 'bedding_tidy',
    '식물 돌보기': 'plant_care',
  };

  @override
  Widget build(BuildContext context) {
    final icon = icons[name];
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
