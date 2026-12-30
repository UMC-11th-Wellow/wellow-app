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
      final name = _controller.text.trim();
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
    return Scaffold(
      appBar: WellowHeader(onBack: () => context.pop()),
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
        child: WellowButton(label: l10n.commonSave, onPressed: _isSaving ? null : _save),
      ),
    );
  }
}
