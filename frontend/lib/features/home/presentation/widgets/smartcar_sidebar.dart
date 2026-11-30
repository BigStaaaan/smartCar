import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/smartcar_logo.dart';
import '../../../authentication/presentation/pages/login_page.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/pages/edit_profile_page.dart';
import '../../../trips/presentation/pages/my_trips_page.dart';
import '../../../university_verification/presentation/pages/university_verification_page.dart';

class SmartCarSidebar extends ConsumerWidget {
  const SmartCarSidebar({
    super.key,
    required this.selectedLabel,
    this.isPersistent = false,
    this.onSwitchMode,
  });

  final String selectedLabel;
  final bool isPersistent;
  final VoidCallback? onSwitchMode;

  static const _drawerBg = Color(0xFF141026);
  static const _surfaceDark = Color(0xFF1E183A);
  static const _borderPurple = Color(0xFF2F2854);
  static const _lavender = Color(0xFFC2C1FF);
  static const _mutedLavender = Color(0xFF9E9BC7);
  static const _logoutPink = Color(0xFFFB7185);

  void _navigateTo(BuildContext context, Widget page) {
    if (!isPersistent) {
      Navigator.of(context).pop();
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  void _showPlaceholder(BuildContext context, String title) {
    if (!isPersistent) {
      Navigator.of(context).pop();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title is coming soon.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
    final shouldDisconnect = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to log out of your SmartCar account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay Connected'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldDisconnect != true || !context.mounted) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final authNotifier = ref.read(authProvider.notifier);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (_) => false,
    );
    try {
      await authNotifier.signOut();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final fullName = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : 'SmartCar Student';
    final email = user?.email ?? '';
    final photoUrl = user?.photoUrl;
    final isVerified = (user?.isUniversityVerified ?? false) ||
        (user?.isVerifiedStudent ?? false);
    final isDriver = user?.activeMode == 'DRIVER';

    final content = SafeArea(
      child: Column(
        children: [
          // A. Brand Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SmartCarLogo(
                        variant: SmartCarLogoVariant.monochromeWhite,
                        symbolSize: 28,
                        wordmarkFontSize: 20,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ride Together. Go Further.',
                        style: AppTypography.bodySm.copyWith(
                          color: _mutedLavender,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isPersistent)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: _lavender,
                    tooltip: 'Close',
                  ),
              ],
            ),
          ),

          // B. User Profile Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _DrawerProfileHeader(
              fullName: fullName,
              subtitle: email,
              photoUrl: photoUrl,
              isVerified: isVerified,
              onTap: () => _navigateTo(context, const EditProfilePage()),
            ),
          ),

          const SizedBox(height: 14),

          // C. Passenger / Driver Mode Switcher
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _ModeSwitcher(
              isDriver: isDriver,
              isLoading: authState.isLoading,
              onSelectDriver: (targetDriver) {
                if (targetDriver == isDriver) {
                  if (!isPersistent) Navigator.of(context).pop();
                  return;
                }
                if (!isPersistent) Navigator.of(context).pop();
                if (onSwitchMode != null) {
                  onSwitchMode!();
                } else {
                  ref.read(authProvider.notifier).switchMode(
                        targetDriver ? 'DRIVER' : 'PASSENGER',
                      );
                }
              },
            ),
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: _borderPurple),

          // D. Navigation Menu (exact required order)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              children: [
                _DrawerNavigationItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Profile',
                  selected:
                      selectedLabel == 'Profile' || selectedLabel == 'profile',
                  onTap: () => _navigateTo(context, const EditProfilePage()),
                ),
                _DrawerNavigationItem(
                  icon: Icons.history_rounded,
                  label: 'History',
                  selected: selectedLabel == 'History',
                  onTap: () => _navigateTo(context, const MyTripsPage()),
                ),
                _DrawerNavigationItem(
                  icon: Icons.support_agent_rounded,
                  label: 'Support',
                  selected: selectedLabel == 'Support',
                  onTap: () => _showPlaceholder(context, 'Support'),
                ),
                _DrawerNavigationItem(
                  icon: Icons.help_outline_rounded,
                  label: 'FAQ',
                  selected: selectedLabel == 'FAQ',
                  onTap: () => _showPlaceholder(context, 'FAQ'),
                ),
                _DrawerNavigationItem(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  selected: selectedLabel == 'Settings',
                  onTap: () => _showPlaceholder(context, 'Settings'),
                ),
                _DrawerNavigationItem(
                  icon: Icons.school_outlined,
                  label: 'Edu – University Verification',
                  selected: selectedLabel == 'Edu',
                  onTap: () => _navigateTo(
                    context,
                    const UniversityVerificationPage(),
                  ),
                ),
              ],
            ),
          ),

          // E. Bottom Section
          _DrawerFooter(
            isLoading: authState.isLoading,
            onLogout: () => _confirmDisconnect(context, ref),
          ),
        ],
      ),
    );

    if (isPersistent) {
      return Container(
        width: 296,
        decoration: const BoxDecoration(
          color: _drawerBg,
          border: Border(
            right: BorderSide(color: _borderPurple),
          ),
        ),
        child: content,
      );
    }

    return Drawer(
      width: 304,
      backgroundColor: _drawerBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: content,
    );
  }
}

class _DrawerProfileHeader extends StatelessWidget {
  const _DrawerProfileHeader({
    required this.fullName,
    required this.subtitle,
    required this.photoUrl,
    required this.isVerified,
    required this.onTap,
  });

  final String fullName;
  final String subtitle;
  final String? photoUrl;
  final bool isVerified;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final initial = fullName.isNotEmpty ? fullName[0].toUpperCase() : 'S';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SmartCarSidebar._surfaceDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SmartCarSidebar._borderPurple),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.25),
                backgroundImage: (photoUrl != null && photoUrl!.isNotEmpty)
                    ? NetworkImage(photoUrl!)
                    : null,
                child: (photoUrl == null || photoUrl!.isEmpty)
                    ? Text(
                        initial,
                        style: AppTypography.bodyLg.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMd.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: AppColors.primaryContainer,
                          ),
                        ],
                      ],
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: SmartCarSidebar._mutedLavender,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: SmartCarSidebar._lavender,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeSwitcher extends StatelessWidget {
  const _ModeSwitcher({
    required this.isDriver,
    required this.isLoading,
    required this.onSelectDriver,
  });

  final bool isDriver;
  final bool isLoading;
  final ValueChanged<bool> onSelectDriver;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ModeTile(
            icon: Icons.person_rounded,
            label: 'Passenger',
            description: 'Find a ride',
            selected: !isDriver,
            onTap: isLoading ? null : () => onSelectDriver(false),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ModeTile(
            icon: Icons.directions_car_rounded,
            label: 'Driver',
            description: 'Offer a ride',
            selected: isDriver,
            onTap: isLoading ? null : () => onSelectDriver(true),
          ),
        ),
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: selected ? null : SmartCarSidebar._surfaceDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primaryContainer
                  : SmartCarSidebar._borderPurple,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? Colors.white : SmartCarSidebar._lavender,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppTypography.bodyMd.copyWith(
                  color: selected ? Colors.white : SmartCarSidebar._lavender,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: AppTypography.bodySm.copyWith(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.85)
                      : SmartCarSidebar._mutedLavender,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerNavigationItem extends StatelessWidget {
  const _DrawerNavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.25)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 3,
                  height: selected ? 20 : 0,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Icon(
                  icon,
                  size: 21,
                  color: selected ? Colors.white : SmartCarSidebar._lavender,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      color:
                          selected ? Colors.white : SmartCarSidebar._lavender,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerFooter extends StatelessWidget {
  const _DrawerFooter({
    required this.isLoading,
    required this.onLogout,
  });

  final bool isLoading;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1, color: SmartCarSidebar._borderPurple),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isLoading ? null : onLogout,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          size: 20,
                          color: SmartCarSidebar._logoutPink,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Logout',
                          style: AppTypography.bodyMd.copyWith(
                            color: SmartCarSidebar._logoutPink,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'v1.0.0',
                  style: AppTypography.bodySm.copyWith(
                    color: SmartCarSidebar._mutedLavender.withValues(alpha: 0.7),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
