import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';
import 'package:wellow_app/core/widgets/wellow_text_field.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';
import 'package:wellow_app/features/my/application/my_profile_notifier.dart';

/// F7-02 부르는 이름 바꾸기. 저장하면 마이 화면으로 돌아간다.
class CallNameScreen extends ConsumerStatefulWidget {
  const CallNameScreen({super.key});

  static const path = '/my/call-name';

  /// API 명세 1.9절: 부르는 이름은 화면 글자 10자까지.
  static const maxLength = 10;

  @override
  ConsumerState<CallNameScreen> createState() => _CallNameScreenState();
}

class _CallNameScreenState extends ConsumerState<CallNameScreen> {
  final _controller = TextEditingController();
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller.text = ref.read(myProfileProvider).value?.callName ?? '';
    // 주소로 바로 들어오면 아직 이름을 불러오기 전이다. 불러오면 그때 입력칸을 채운다.
    ref.listenManual(myProfileProvider, (previous, next) {
      if (previous?.hasValue != true && next.hasValue) {
        _controller.text = next.value?.callName ?? '';
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      // 앞뒤 공백은 이름이 아니다. 비었거나 공백만 있으면 이름 없음(null)으로 저장한다(정책서 POL-10).
      // iPhone은 한글을 조합하는 동안 10자를 넘겨 받아 두므로, 저장할 때 한 번 더 자른다.
      final name = _controller.text
          .trim()
          .characters
          .take(CallNameScreen.maxLength)
          .toString()
          .trim();
      await ref.read(myProfileProvider.notifier).updateCallName(name.isEmpty ? null : name);
      if (mounted) context.pop();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorMessage(l10n, error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final secondaryStyle = WellowTextStyles.b7.copyWith(
      color: WellowColors.onSurfaceContainerHighest,
    );
    // 이름을 불러오기 전에 저장하면 원래 이름이 지워진다.
    final isLoaded = ref.watch(myProfileProvider).hasValue;
    // 저장하는 동안 뒤로 가면, 저장이 끝난 뒤 한 번 더 닫혀 마이 화면까지 닫힌다.
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: WellowHeader(
          onBack: () {
            if (!_isSaving) context.pop();
          },
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            WellowSpacing.s20,
            WellowSpacing.s16,
            WellowSpacing.s20,
            WellowSpacing.s16,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.callNameTitle,
                style: WellowTextStyles.t3.copyWith(color: WellowColors.onSurface),
              ),
            ),
            const SizedBox(height: WellowSpacing.s8),
            Text(l10n.callNameDescription, style: secondaryStyle),
            const SizedBox(height: WellowSpacing.s24),
            const Center(child: WellyCharacter(pose: WellyPose.greet, width: 136)),
            const SizedBox(height: WellowSpacing.s20),
            WellowTextField(
              controller: _controller,
              maxLength: CallNameScreen.maxLength,
              semanticLabel: l10n.myCallName,
            ),
            const SizedBox(height: WellowSpacing.s16),
            Text(l10n.callNameHelp, style: secondaryStyle),
          ],
        ),
        bottomNavigationBar: WellowBottomAction(
          child: WellowButton(
            label: l10n.commonSave,
            onPressed: _isSaving || !isLoaded ? null : _save,
          ),
        ),
      ),
    );
  }
}
