import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';

const driverSurface = AppColors.background;
const driverText = AppColors.onSurface;
const driverAccent = AppColors.primary;
const driverOnAccent = AppColors.onPrimary;
const driverHighlight = AppColors.primaryContainer;
const driverOutline = AppColors.surfaceStroke;
const driverError = AppColors.error;
const driverPageMargin = 24.0;
const driverSectionGap = 16.0;
const driverActionHeight = 56.0;
const driverCanvasGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [
    AppColors.canvasGradientTop,
    AppColors.canvasGradientMid,
    AppColors.canvasGradientBottom,
  ],
);
const driverFrostedSurface = AppColors.canvasGradientBottom;

ThemeData driverTheme() {
  final theme = AppTheme.light;
  final text = theme.textTheme;
  return theme.copyWith(
    appBarTheme: theme.appBarTheme.copyWith(
      backgroundColor: driverAccent,
      foregroundColor: driverOnAccent,
    ),
    textTheme: text.copyWith(
      displaySmall: text.displayLarge,
      titleLarge: text.headlineMedium,
      titleSmall: text.headlineSmall,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: theme.elevatedButtonTheme.style,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: driverText,
        backgroundColor: AppColors.surfaceContainerLowest,
        side: const BorderSide(color: driverOutline),
        shape: const StadiumBorder(),
      ),
    ),
  );
}

/// A compact title banner for Driver screens that already have their own navigation.
class DriverSectionHeader extends StatelessWidget {
  const DriverSectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: driverAccent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: driverOnAccent)),
        ),
      );
}

class DriverIconTile extends StatelessWidget {
  const DriverIconTile(this.icon, {super.key, this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.primaryFixed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: driverAccent, size: 20),
      );
}

class DriverCard extends StatelessWidget {
  const DriverCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = 20,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double padding;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: EdgeInsets.all(padding), child: child),
        ),
      );
}
