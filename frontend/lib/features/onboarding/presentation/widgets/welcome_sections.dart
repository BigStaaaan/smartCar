import 'package:flutter/material.dart';
import '../../../../shared/widgets/smartcar_logo.dart';

/// Full-screen campus photograph with multi-layer purple overlays and
/// the upper-right decorative purple ring.
class WelcomeBackground extends StatelessWidget {
  const WelcomeBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/welcome_background.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
        // Soft purple atmospheric tint + deep-purple bottom readability gradient
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.26, 0.56, 0.78, 1.0],
              colors: [
                Color(0xB81E0845),
                Color(0x7A2E0F66),
                Color(0x6632145D),
                Color(0xE0241044),
                Color(0xFA190933),
              ],
            ),
          ),
        ),
        // Subtle edge vignette preserving center campus clarity
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0x33241044),
                Color(0x00241044),
                Color(0x33241044),
              ],
            ),
          ),
        ),
        // Upper-right decorative purple arc
        Positioned(
          top: size.height * 0.04,
          right: -size.width * 0.28,
          child: IgnorePointer(
            child: Container(
              width: size.width * 0.68,
              height: size.width * 0.68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFB58AFF).withValues(alpha: 0.28),
                  width: 34,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Upper-left SmartCar brand header with official symbol, two-tone wordmark, and tagline.
class SmartCarBrandHeader extends StatelessWidget {
  const SmartCarBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SmartCarLogo(
          variant: SmartCarLogoVariant.iconOnly,
          symbolSize: 52,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                const TextSpan(
                  children: [
                    TextSpan(
                      text: 'Smart',
                      style: TextStyle(color: Colors.white),
                    ),
                    TextSpan(
                      text: 'Car',
                      style: TextStyle(color: Color(0xFF923EFF)),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Ride Together. Go Further.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Main editorial hero title and two-line subtitle.
class WelcomeHeroContent extends StatelessWidget {
  const WelcomeHeroContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            const TextSpan(
              children: [
                TextSpan(
                  text: 'Smart',
                  style: TextStyle(color: Colors.white),
                ),
                TextSpan(
                  text: 'Car',
                  style: TextStyle(color: Color(0xFF923EFF)),
                ),
              ],
            ),
            style: const TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
              height: 1.05,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(
                text: 'Your campus ride,\nmade ',
                style: TextStyle(color: Colors.white),
              ),
              TextSpan(
                text: 'easier.',
                style: TextStyle(color: Color(0xFF923EFF)),
              ),
            ],
          ),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            height: 1.22,
          ),
        ),
      ],
    );
  }
}

/// Three horizontal feature indicators separated by thin vertical dividers.
class WelcomeFeatureHighlights extends StatelessWidget {
  const WelcomeFeatureHighlights({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          flex: 10,
          child: _FeatureItem(
            icon: Icons.verified_user_rounded,
            label: 'Safe &\nTrusted',
          ),
        ),
        _divider(),
        const Expanded(
          flex: 13,
          child: _FeatureItem(
            icon: Icons.groups_rounded,
            label: 'Campus\nCommunity',
          ),
        ),
        _divider(),
        const Expanded(
          flex: 10,
          child: _FeatureItem(
            icon: Icons.bolt_rounded,
            label: 'Travel\nTogether',
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: Colors.white.withValues(alpha: 0.24),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF9B45F5), size: 20),
          const SizedBox(width: 5),
          Text(
            label,
            maxLines: 2,
            softWrap: false,
            style: const TextStyle(
              color: Color(0xFFE6DCFF),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
