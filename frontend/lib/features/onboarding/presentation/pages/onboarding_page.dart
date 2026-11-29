import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../authentication/presentation/pages/login_page.dart';
import '../../../authentication/presentation/pages/register_page.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/welcome_buttons.dart';
import '../widgets/welcome_sections.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  void _navigateToRegister(BuildContext context, WidgetRef ref) {
    ref.read(onboardingProvider.notifier).complete();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const RegisterPage(),
      ),
    );
  }

  void _navigateToLogin(BuildContext context, WidgetRef ref) {
    ref.read(onboardingProvider.notifier).complete();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const LoginPage(),
      ),
    );
  }

  void _handleGuestAccess(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('University Verification Required'),
        content: const Text(
          'SmartCar rides are exclusive to verified university students and staff. '
          'Sign in or create an account with your university email to browse and book campus rides.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _navigateToLogin(context, ref);
            },
            child: const Text('Sign In'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _navigateToRegister(context, ref);
            },
            child: const Text('Get Started'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const WelcomeBackground(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SmartCarBrandHeader(),
                            const Spacer(flex: 6),
                            const WelcomeHeroContent(),
                            const SizedBox(height: 22),
                            const WelcomeFeatureHighlights(),
                            const SizedBox(height: 26),
                            WelcomePrimaryButton(
                              onPressed: () => _navigateToRegister(context, ref),
                            ),
                            const SizedBox(height: 14),
                            WelcomeSecondaryButton(
                              onPressed: () => _navigateToLogin(context, ref),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: GuestAccessButton(
                                onPressed: () => _handleGuestAccess(context, ref),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
