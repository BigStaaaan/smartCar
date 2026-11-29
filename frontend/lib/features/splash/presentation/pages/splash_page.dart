import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/smartcar_logo.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../onboarding/presentation/pages/onboarding_page.dart';
import '../../../profile/presentation/pages/edit_profile_page.dart';
import '../providers/splash_provider.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _ambientController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _logoFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutBack),
      ),
    );
    _taglineFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _introController.value = 1.0;
      } else {
        _introController.forward();
        _ambientController.repeat(reverse: true);
      }
      ref.read(splashProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    _introController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _navigateTo(SplashDestination destination) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final Widget target = switch (destination) {
      SplashDestination.home => const HomePage(),
      SplashDestination.profileCompletion => const EditProfilePage(),
      SplashDestination.onboarding => const OnboardingPage(),
    };

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SplashState>(splashProvider, (previous, next) {
      if (next.status == SplashStatus.ready && next.destination != null) {
        _navigateTo(next.destination!);
      }
    });

    final splashState = ref.watch(splashProvider);
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Deep purple campus night gradient
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: [0.0, 0.48, 1.0],
                colors: [
                  Color(0xFF190933),
                  Color(0xFF241044),
                  Color(0xFF32145D),
                ],
              ),
            ),
          ),

          // Upper-right decorative purple ring matching Welcome Screen
          Positioned(
            top: -size.width * 0.16,
            right: -size.width * 0.24,
            child: IgnorePointer(
              child: Container(
                width: size.width * 0.68,
                height: size.width * 0.68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFB58AFF).withValues(alpha: 0.16),
                    width: 32,
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Ambient pulsing halo + floating SmartCar logo
                    AnimatedBuilder(
                      animation: _ambientController,
                      builder: (context, child) {
                        final t = _ambientController.value;
                        final floatY = math.sin(t * math.pi) * -4.0;
                        final haloScale = 0.94 + (t * 0.16);
                        final haloOpacity = 0.34 - (t * 0.18);

                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Transform.scale(
                              scale: haloScale,
                              child: Container(
                                width: 170,
                                height: 170,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      const Color(0xFF923EFF)
                                          .withValues(alpha: haloOpacity),
                                      const Color(0xFF923EFF)
                                          .withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(0, floatY),
                              child: child,
                            ),
                          ],
                        );
                      },
                      child: FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: const SmartCarLogo(
                            variant: SmartCarLogoVariant.monochromeWhite,
                            symbolSize: 108,
                            wordmarkFontSize: 36,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeTransition(
                      opacity: _taglineFade,
                      child: SlideTransition(
                        position: _taglineSlide,
                        child: Text(
                          'Ride Together. Go Further.',
                          style: AppTypography.bodyMd.copyWith(
                            color: const Color(0xFFE6DCFF),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    if (splashState.status == SplashStatus.error) ...[
                      Text(
                        splashState.errorMessage ?? 'Initialization failed.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton(
                            onPressed: () =>
                                ref.read(splashProvider.notifier).initialize(),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(120, 44),
                            ),
                            child: const Text('Retry'),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () =>
                                _navigateTo(SplashDestination.onboarding),
                            child: const Text(
                              'Continue',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      FadeTransition(
                        opacity: _taglineFade,
                        child: _ShimmerProgressBar(
                          animation: _ambientController,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShimmerProgressBar extends StatelessWidget {
  final Animation<double> animation;

  const _ShimmerProgressBar({required this.animation});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      height: 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withValues(alpha: 0.14),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          return FractionallySizedBox(
            alignment: Alignment(-1.0 + (animation.value * 2.0), 0),
            widthFactor: 0.42,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFA855F7),
                    Color(0xFF923EFF),
                    Color(0xFFE6DCFF),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
