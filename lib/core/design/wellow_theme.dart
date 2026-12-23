import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

final wellowTheme = ThemeData(
  fontFamily: WellowTextStyles.fontFamily,
  scaffoldBackgroundColor: WellowColors.surface,
  colorScheme: ColorScheme.fromSeed(
    seedColor: WellowColors.primary,
    primary: WellowColors.primary,
    onPrimary: WellowColors.onPrimary,
    secondary: WellowColors.secondary,
    surface: WellowColors.surface,
    onSurface: WellowColors.onSurface,
  ),
);
