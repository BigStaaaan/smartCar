import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

enum SmartCarLogoVariant {
  primary,
  horizontal,
  iconOnly,
  monochromeWhite,
  monochromeDark,
}

/// Reusable SmartCar brand logo widget.
/// Renders the modern front-facing car silhouette + overhead mobility arc
/// and two-tone SmartCar wordmark.
class SmartCarLogo extends StatelessWidget {
  final SmartCarLogoVariant variant;
  final double symbolSize;
  final double wordmarkFontSize;

  const SmartCarLogo({
    super.key,
    this.variant = SmartCarLogoVariant.primary,
    this.symbolSize = 84,
    this.wordmarkFontSize = 30,
  });

  @override
  Widget build(BuildContext context) {
    final symbol = Semantics(
      label: 'SmartCar logo',
      image: true,
      child: CustomPaint(
        size: Size.square(symbolSize),
        painter: _SmartCarSymbolPainter(variant: variant),
      ),
    );

    if (variant == SmartCarLogoVariant.iconOnly) {
      return symbol;
    }

    final wordmark = _buildWordmark();

    if (variant == SmartCarLogoVariant.horizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          symbol,
          SizedBox(width: symbolSize * 0.22),
          wordmark,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        symbol,
        SizedBox(height: symbolSize * 0.16),
        wordmark,
      ],
    );
  }

  Widget _buildWordmark() {
    final isWhite = variant == SmartCarLogoVariant.monochromeWhite;
    final isDark = variant == SmartCarLogoVariant.monochromeDark;

    final baseStyle = AppTypography.displayLg.copyWith(
      fontSize: wordmarkFontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.9,
      height: 1.08,
    );

    if (isWhite) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Smart',
              style: baseStyle.copyWith(color: Colors.white),
            ),
            TextSpan(
              text: 'Car',
              style: baseStyle.copyWith(color: const Color(0xFF923EFF)),
            ),
          ],
        ),
      );
    }
    if (isDark) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Smart',
              style: baseStyle.copyWith(color: const Color(0xFF241044)),
            ),
            TextSpan(
              text: 'Car',
              style: baseStyle.copyWith(color: const Color(0xFF923EFF)),
            ),
          ],
        ),
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Smart',
            style: baseStyle.copyWith(color: AppColors.onSurface),
          ),
          TextSpan(
            text: 'Car',
            style: baseStyle.copyWith(color: const Color(0xFF923EFF)),
          ),
        ],
      ),
    );
  }
}

class _SmartCarSymbolPainter extends CustomPainter {
  final SmartCarLogoVariant variant;

  const _SmartCarSymbolPainter({required this.variant});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 128.0;
    canvas.save();
    canvas.scale(scale, scale);

    final isDarkBg = variant == SmartCarLogoVariant.monochromeWhite;

    const arcGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFA855F7), Color(0xFF923EFF), Color(0xFF6F2BD9)],
      stops: [0.0, 0.55, 1.0],
    );

    const purpleBodyGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF923EFF), Color(0xFF6F2BD9)],
    );

    final arcPaint = Paint()
      ..shader = arcGradient.createShader(const Rect.fromLTWH(16, 18, 96, 56));

    final bodyPaint = isDarkBg
        ? (Paint()..color = Colors.white)
        : (Paint()
          ..shader = purpleBodyGradient
              .createShader(const Rect.fromLTWH(22, 34, 84, 62)));

    final mirrorPaint = Paint()
      ..color = isDarkBg ? Colors.white : const Color(0xFF6F2BD9);
    final windshieldPaint = Paint()
      ..color = isDarkBg ? const Color(0xFF6F2BD9) : Colors.white;
    final headlightPaint = Paint()
      ..color = isDarkBg ? const Color(0xFF923EFF) : Colors.white;
    final grillePaint = Paint()
      ..color = isDarkBg
          ? const Color(0xFF6F2BD9).withValues(alpha: 0.88)
          : Colors.white.withValues(alpha: 0.9);

    // 1. Smooth overhead mobility arc
    final arcPath = Path()
      ..moveTo(18, 68)
      ..cubicTo(21, 38, 40, 18, 64, 18)
      ..cubicTo(88, 18, 107, 38, 110, 68)
      ..cubicTo(105, 46, 87, 30, 64, 30)
      ..cubicTo(41, 30, 23, 46, 18, 68)
      ..close();
    canvas.drawPath(arcPath, arcPaint);

    // 2. Side mirrors
    final leftMirror = Path()
      ..moveTo(22, 61)
      ..cubicTo(18.5, 61, 17, 63, 17, 65.5)
      ..cubicTo(17, 67.5, 18.8, 68.5, 22, 68.5)
      ..lineTo(26, 68.5)
      ..lineTo(26, 61)
      ..close();
    canvas.drawPath(leftMirror, mirrorPaint);

    final rightMirror = Path()
      ..moveTo(106, 61)
      ..cubicTo(109.5, 61, 111, 63, 111, 65.5)
      ..cubicTo(111, 67.5, 109.2, 68.5, 106, 68.5)
      ..lineTo(102, 68.5)
      ..lineTo(102, 61)
      ..close();
    canvas.drawPath(rightMirror, mirrorPaint);

    // 3. Front-facing modern car silhouette
    final carPath = Path()
      ..moveTo(34, 62)
      ..lineTo(42.5, 42)
      ..cubicTo(44.5, 37.2, 48.8, 35, 54, 35)
      ..lineTo(74, 35)
      ..cubicTo(79.2, 35, 83.5, 37.2, 85.5, 42)
      ..lineTo(94, 62)
      ..cubicTo(101.5, 64, 106, 69.2, 106, 77)
      ..lineTo(106, 89)
      ..cubicTo(106, 93, 103, 96, 99, 96)
      ..lineTo(91.5, 96)
      ..cubicTo(88.5, 96, 86.5, 94, 86.5, 91)
      ..lineTo(86.5, 88.5)
      ..lineTo(41.5, 88.5)
      ..lineTo(41.5, 91)
      ..cubicTo(41.5, 94, 39.5, 96, 36.5, 96)
      ..lineTo(29, 96)
      ..cubicTo(25, 96, 22, 93, 22, 89)
      ..lineTo(22, 77)
      ..cubicTo(22, 69.2, 26.5, 64, 34, 62)
      ..close();
    canvas.drawPath(carPath, bodyPaint);

    // 4. Windshield
    final windshieldPath = Path()
      ..moveTo(40.5, 60)
      ..lineTo(46.5, 44.5)
      ..cubicTo(47.8, 41.2, 50.6, 40, 54.2, 40)
      ..lineTo(73.8, 40)
      ..cubicTo(77.4, 40, 80.2, 41.2, 81.5, 44.5)
      ..lineTo(87.5, 60)
      ..cubicTo(73, 57.5, 55, 57.5, 40.5, 60)
      ..close();
    canvas.drawPath(windshieldPath, windshieldPaint);

    // 5. Sleek headlights
    final leftLight = Path()
      ..moveTo(28.5, 72.5)
      ..cubicTo(33, 70.8, 39.5, 71.8, 43.5, 75)
      ..cubicTo(40.2, 78.2, 33.5, 78.2, 28.5, 75.8)
      ..cubicTo(27.5, 75.3, 27.5, 73, 28.5, 72.5)
      ..close();
    canvas.drawPath(leftLight, headlightPaint);

    final rightLight = Path()
      ..moveTo(99.5, 72.5)
      ..cubicTo(95, 70.8, 88.5, 71.8, 84.5, 75)
      ..cubicTo(87.8, 78.2, 94.5, 78.2, 99.5, 75.8)
      ..cubicTo(100.5, 75.3, 100.5, 73, 99.5, 72.5)
      ..close();
    canvas.drawPath(rightLight, headlightPaint);

    // 6. Front grille
    final grille = Path()
      ..moveTo(51, 77.5)
      ..lineTo(77, 77.5)
      ..cubicTo(78.8, 77.5, 79.8, 79.2, 78.8, 80.8)
      ..lineTo(76.8, 83.8)
      ..cubicTo(75.9, 85.1, 74.4, 85.8, 72.8, 85.8)
      ..lineTo(55.2, 85.8)
      ..cubicTo(53.6, 85.8, 52.1, 85.1, 51.2, 83.8)
      ..lineTo(49.2, 80.8)
      ..cubicTo(48.2, 79.2, 49.2, 77.5, 51, 77.5)
      ..close();
    canvas.drawPath(grille, grillePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SmartCarSymbolPainter oldDelegate) =>
      oldDelegate.variant != variant;
}
