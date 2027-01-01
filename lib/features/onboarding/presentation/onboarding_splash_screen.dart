import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// F1-01 스플래시. iPhone 시작 화면(LaunchScreen)과 같은 로고를 같은 자리에 둬서 이어져 보이게 한다.
class OnboardingSplashScreen extends StatefulWidget {
  const OnboardingSplashScreen({required this.onDone, super.key});

  /// [duration]이 지나거나 화면을 누르면 한 번만 불린다.
  final VoidCallback onDone;

  static const duration = Duration(milliseconds: 1400);
  static const logo = AssetImage('assets/images/img_logo_symbol.png');

  @override
  State<OnboardingSplashScreen> createState() => _OnboardingSplashScreenState();
}

class _OnboardingSplashScreenState extends State<OnboardingSplashScreen> {
  Timer? _timer;
  var _isDone = false;

  @override
  void initState() {
    super.initState();
    // 앱을 켠 직후에는 첫 장면을 그리는 데 오래 걸릴 수 있어, 로고를 그린 뒤부터 센다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _timer = Timer(OnboardingSplashScreen.duration, _finish);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _finish() {
    if (_isDone) return;
    _isDone = true;
    _timer?.cancel();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Center(
          child: Image(
            image: OnboardingSplashScreen.logo,
            width: 160,
            height: 110,
            semanticLabel: AppLocalizations.of(context).appTitle,
          ),
        ),
      ),
    );
  }
}
