import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_divider.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';
import 'package:wellow_app/features/routine/application/today_routines_notifier.dart';
import 'package:wellow_app/features/routine/data/today_routines.dart';
import 'package:wellow_app/features/routine/presentation/routine_result_sheet.dart';
import 'package:wellow_app/features/routine/presentation/routine_today_tile.dart';

/// F3-01 오늘의 루틴. 오늘 현황과 할 일을 보고, 오른쪽 원을 눌러 결과를 고른다.
/// 등록한 루틴이 없으면 첫 루틴을 추가하라고 안내한다(F3-01c).
class RoutineTodayScreen extends ConsumerStatefulWidget {
  const RoutineTodayScreen({required this.onAdd, super.key});

  /// 루틴 추가를 누르면 할 일. null이면 누를 수 없다.
  final VoidCallback? onAdd;

  @override
  ConsumerState<RoutineTodayScreen> createState() => _RoutineTodayScreenState();
}

class _RoutineTodayScreenState extends ConsumerState<RoutineTodayScreen> {
  // 앱을 켜 둔 채 새벽 4시가 지나거나 통화에서 결과가 채워질 수 있어 돌아올 때 다시 불러온다.
  late final AppLifecycleListener _lifecycle; // initState에서 한 번만 만든다.

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(todayRoutinesProvider));
  }

  /// 다른 탭에 있거나 위에 다른 화면이 열려 가려진 동안 false다.
  bool _isShown = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 탭은 화면을 지우지 않으므로, 다시 보일 때 새로 불러온다. 다른 화면에서 루틴이 바뀌었을 수 있다.
    final wasShown = _isShown;
    _isShown = TickerMode.valuesOf(context).enabled;
    if (wasShown || !_isShown) return;
    // 그리는 중에는 Provider를 바꿀 수 없다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(todayRoutinesProvider);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(todayRoutinesProvider);
    final routines = state.value;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: switch (state) {
          AsyncValue(:final value?) => _Content(routines: value, onAdd: widget.onAdd),
          AsyncValue(:final error?, isLoading: false) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(todayRoutinesProvider),
          ),
          _ => Center(
            child: CircularProgressIndicator(
              color: WellowColors.primary,
              semanticsLabel: l10n.routineTodayLoading,
            ),
          ),
        },
      ),
      bottomNavigationBar: routines != null && routines.items.isEmpty
          ? WellowBottomAction(
              child: WellowButton(label: l10n.routineTodayEmptyAction, onPressed: widget.onAdd),
            )
          : null,
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.routines, required this.onAdd});

  final TodayRoutines routines;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final isEmpty = routines.items.isEmpty;
    // 빈 화면 안내는 남은 자리의 가운데에 두고, 글자가 커서 넘치면 함께 스크롤한다.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            WellowSpacing.s20,
            WellowSpacing.s8,
            WellowSpacing.s20,
            0,
          ),
          // 등록 전에는 아래에 큰 추가 버튼이 있어 `+`를 두지 않는다(F3-01c).
          sliver: SliverToBoxAdapter(
            child: _Header(date: routines.date, hasAdd: !isEmpty, onAdd: onAdd),
          ),
        ),
        if (isEmpty)
          const SliverFillRemaining(hasScrollBody: false, child: Center(child: _Empty()))
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              WellowSpacing.s20,
              WellowSpacing.s12,
              WellowSpacing.s20,
              WellowSpacing.s24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            sliver: SliverToBoxAdapter(child: _Routines(routines: routines)),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.date, required this.hasAdd, required this.onAdd});

  final DateTime date;
  final bool hasAdd;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.routineTodayDate(date),
          style: WellowTextStyles.b8.copyWith(color: WellowColors.onSurfaceContainerHighest),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _AddButton.tapSize),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(l10n.routineTodayTitle, style: WellowTextStyles.t3),
                ),
              ),
              if (hasAdd) _AddButton(onTap: onAdd),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback? onTap;

  static const double tapSize = 44;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: AppLocalizations.of(context).routineTodayAdd,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: tapSize / 2,
        child: SizedBox(
          height: tapSize,
          width: tapSize,
          child: Align(
            // 보이는 원(40)의 오른쪽 끝을 Figma처럼 본문 끝에 맞춘다.
            alignment: Alignment.centerRight,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: WellowColors.surfaceLow,
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset('assets/icons/ic_add.svg', width: 20, height: 20),
            ),
          ),
        ),
      ),
    );
  }
}

class _Routines extends ConsumerWidget {
  const _Routines({required this.routines});

  final TodayRoutines routines;

  Future<void> _check(BuildContext context, WidgetRef ref, TodayRoutine routine) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(todayRoutinesProvider.notifier);
    final result = await showRoutineResultSheet(context, routine);
    if (result == null || !context.mounted) return;
    // 시트를 연 사이 목록이 바뀌었을 수 있어 지금 결과와 비교한다.
    final items = ref.read(todayRoutinesProvider).value?.items ?? const [];
    if (items.any((item) => item.id == routine.id && item.result == result)) return;
    messenger.hideCurrentSnackBar();
    try {
      await notifier.check(routine.id, result);
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage(l10n, error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = routines.today;
    final next = today.where((item) => item.isUnchecked).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (today.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: WellowSpacing.s32),
            child: Text(
              l10n.routineTodayNothing,
              textAlign: TextAlign.center,
              style: WellowTextStyles.b7.copyWith(color: WellowColors.onSurfaceContainerHighest),
            ),
          )
        else ...[
          _Progress(practiced: routines.practicedCount, total: today.length),
          const SizedBox(height: WellowSpacing.s20),
          for (final routine in today) ...[
            if (routine != today.first)
              const Padding(
                // 선은 아이콘을 빼고 이름부터 시작한다.
                padding: EdgeInsets.only(left: 40 + WellowSpacing.s12),
                child: WellowDivider.list(),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: WellowSpacing.s4),
              child: RoutineTodayTile(
                routine: routine,
                isNext: routine == next,
                onCheck: routines.savingIds.contains(routine.id)
                    ? null
                    : () => _check(context, ref, routine),
              ),
            ),
          ],
          const SizedBox(height: WellowSpacing.s16),
        ],
        // 펼쳐서 보는 것(F3-01b)은 스프린트 2에서 만든다. 그때 `›`와 누르는 동작을 넣는다.
        if (routines.offCount > 0) _OffCount(count: routines.offCount),
      ],
    );
  }
}

/// `2개 실천`, `전체 4개`와 루틴 수만큼 나뉜 막대.
class _Progress extends StatelessWidget {
  const _Progress({required this.practiced, required this.total});

  final int practiced;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.routineTodayPracticed(practiced),
                style: WellowTextStyles.t7.copyWith(color: WellowColors.primary),
              ),
            ),
            const SizedBox(width: WellowSpacing.s8),
            Text(
              l10n.routineTodayTotal(total),
              style: WellowTextStyles.b8.copyWith(color: WellowColors.onSurfaceContainerHighest),
            ),
          ],
        ),
        const SizedBox(height: WellowSpacing.s12),
        Row(
          spacing: WellowSpacing.s4,
          children: [
            for (var i = 0; i < total; i++)
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < practiced ? WellowColors.primary : WellowColors.onSurfaceLowest,
                    borderRadius: const BorderRadius.all(Radius.circular(2)),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _OffCount extends StatelessWidget {
  const _OffCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(
        horizontal: WellowSpacing.s24,
        vertical: WellowSpacing.s16,
      ),
      decoration: const BoxDecoration(
        color: WellowColors.surfaceLowest,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: Text(AppLocalizations.of(context).routineTodayOff(count), style: WellowTextStyles.t7),
    );
  }
}

/// F3-01c 등록한 루틴이 없을 때.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(WellowSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 146,
            child: Center(child: WellyCharacter(pose: WellyPose.tilt, width: 133)),
          ),
          const SizedBox(height: WellowSpacing.s20),
          Text(
            l10n.routineTodayEmptyTitle,
            textAlign: TextAlign.center,
            style: WellowTextStyles.t3,
          ),
          const SizedBox(height: WellowSpacing.s8),
          Text(
            l10n.routineTodayEmptyBody,
            textAlign: TextAlign.center,
            style: WellowTextStyles.b7.copyWith(color: WellowColors.onSurfaceContainerHighest),
          ),
        ],
      ),
    );
  }
}
