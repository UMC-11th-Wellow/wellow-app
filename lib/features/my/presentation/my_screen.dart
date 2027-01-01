import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/call_minute.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_divider.dart';
import 'package:wellow_app/core/widgets/wellow_list_row.dart';
import 'package:wellow_app/core/widgets/wellow_pill.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';
import 'package:wellow_app/features/my/application/my_profile_notifier.dart';
import 'package:wellow_app/features/my/data/my_profile.dart';
import 'package:wellow_app/features/my/presentation/call_name_screen.dart';

/// F7-01 마이. 아래 탭바는 앱 전체 틀이 맡으므로 여기서는 본문만 그린다.
class MyScreen extends ConsumerWidget {
  const MyScreen({super.key});

  static const path = '/my';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider);
    return Scaffold(
      body: SafeArea(
        child: switch (profile) {
          AsyncData(:final value) => _MyContent(profile: value),
          // 다시 시도하는 동안에는 오류 대신 로딩 표시를 보여 준다.
          AsyncError(:final error, isLoading: false) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(myProfileProvider),
          ),
          _ => const Center(child: CircularProgressIndicator(color: WellowColors.primary)),
        },
      ),
    );
  }
}

class _MyContent extends StatelessWidget {
  const _MyContent({required this.profile});

  final MyProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: WellowSpacing.s16),
      children: [
        _ProfileHeader(profile: profile),
        const SizedBox(height: WellowSpacing.s12),
        _Section(
          title: l10n.mySectionWelly,
          rows: [
            WellowListRow(
              title: l10n.myCallName,
              value: profile.callName ?? '',
              onTap: () => context.push(CallNameScreen.path),
            ),
            WellowListRow(title: l10n.myTone, value: toneLabel(l10n, profile.tone), onTap: null),
            WellowListRow(
              title: l10n.myCallTime,
              value: formatCallTime(l10n, profile.callMinute),
              onTap: null,
            ),
            WellowListRow(title: l10n.myNotifications, onTap: null),
          ],
        ),
        const _SectionDivider(),
        _Section(
          title: l10n.mySectionRecords,
          rows: [
            WellowListRow(
              title: l10n.mySouvenirs,
              value: l10n.mySouvenirCount(profile.souvenirCount),
              onTap: null,
            ),
            WellowListRow(
              title: l10n.myCalendar,
              value: profile.isCalendarConnected ? l10n.myCalendarConnected : '',
              onTap: null,
            ),
            WellowListRow(title: l10n.myMemories, onTap: null),
          ],
        ),
        const _SectionDivider(),
        _Section(
          title: l10n.mySectionAccount,
          rows: [
            WellowListRow(
              title: l10n.mySubscription,
              value: profile.plan == Plan.plus ? l10n.myPlanPlus : '',
              onTap: null,
            ),
            WellowListRow(title: l10n.myConsents, onTap: null),
            WellowListRow(title: l10n.myGuide, onTap: null),
          ],
        ),
        const SizedBox(height: WellowSpacing.s8),
        const _AccountActions(),
      ],
    );
  }
}

/// 웰리, 부르는 이름, 요금제. 플러스일 때만 표시와 다음 결제일이 나온다.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final MyProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final billingDate = profile.nextBillingDate;
    final isPlus = profile.plan == Plan.plus;
    return Padding(
      padding: const EdgeInsets.fromLTRB(WellowSpacing.s16, WellowSpacing.s4, WellowSpacing.s20, 0),
      child: Row(
        children: [
          const WellyCharacter(pose: WellyPose.front, width: 76),
          const SizedBox(width: WellowSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: WellowSpacing.s8,
                  runSpacing: WellowSpacing.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (profile.callName case final callName?)
                      Text(
                        callName,
                        style: WellowTextStyles.t3.copyWith(color: WellowColors.onSurface),
                      ),
                    if (isPlus) WellowPill(label: l10n.myPlusBadge),
                  ],
                ),
                if (isPlus && billingDate != null) ...[
                  const SizedBox(height: WellowSpacing.s8),
                  Text(
                    l10n.myNextBillingDate(billingDate),
                    style: WellowTextStyles.b7.copyWith(
                      color: WellowColors.onSurfaceContainerHighest,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: WellowTextStyles.t7.copyWith(color: WellowColors.onSurface)),
          ),
          const SizedBox(height: WellowSpacing.s4),
          ...rows,
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: WellowSpacing.s12),
      child: WellowDivider.section(),
    );
  }
}

/// 로그아웃(F7-12)과 탈퇴(F7-11). 그 화면을 만들기 전까지는 누를 수 없다.
class _AccountActions extends StatelessWidget {
  const _AccountActions();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: WellowSpacing.s32,
      children: [
        _TextAction(label: l10n.myLogout, onTap: null),
        _TextAction(label: l10n.myDeleteAccount, onTap: null),
      ],
    );
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s12),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: WellowTextStyles.b8.copyWith(color: WellowColors.onSurfaceContainerHighest),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String toneLabel(AppLocalizations l10n, WellyTone tone) => switch (tone) {
  WellyTone.friendly => l10n.toneFriendly,
  WellyTone.gentle => l10n.toneGentle,
  WellyTone.strict => l10n.toneStrict,
};

/// `오후 10:00`처럼 보여 준다. 1440(24:00)은 `오전 12:00`이다.
String formatCallTime(AppLocalizations l10n, int callMinute) {
  final time = timeOfDayFromCallMinute(callMinute);
  final period = time.hour < 12 ? l10n.timeAm : l10n.timePm;
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$period $hour:$minute';
}
