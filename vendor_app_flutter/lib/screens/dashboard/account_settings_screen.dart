import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../main.dart';

/// Account Settings Screen — matches the mockup.
/// Language, Appearance, Privacy, Change Password, Log Out, Delete Account.
class AccountSettingsScreen extends StatelessWidget {
  final VoidCallback onLogout;
  const AccountSettingsScreen({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      body: Column(
        children: [
          _buildAppBar(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                // ── PREFERENCES ──
                const Text('PREFERENCES',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: kTextSecondary,
                        letterSpacing: 1.0)),
                const SizedBox(height: 10),

                _SettingsRow(
                  icon: Icons.language_rounded,
                  iconColor: kPrimaryColor,
                  iconBg: kPrimaryLight,
                  title: 'Language',
                  subtitle: 'English',
                  onTap: () {},
                ),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: appThemeNotifier,
                  builder: (context, themeMode, _) {
                    String subtitle = 'System Default';
                    if (themeMode == ThemeMode.light) subtitle = 'Light Mode';
                    if (themeMode == ThemeMode.dark) subtitle = 'Dark Mode';
                    return _SettingsRow(
                      icon: Icons.palette_outlined,
                      iconColor: const Color(0xFFF59E0B),
                      iconBg: kWarningLight,
                      title: 'Appearance',
                      subtitle: subtitle,
                      onTap: () => _showAppearanceDialog(context),
                    );
                  },
                ),
                _SettingsRow(
                  icon: Icons.shield_outlined,
                  iconColor: kSuccessColor,
                  iconBg: kSuccessLight,
                  title: 'Privacy Settings',
                  subtitle: null,
                  onTap: () {},
                ),
                _SettingsRow(
                  icon: Icons.lock_outline_rounded,
                  iconColor: const Color(0xFF6366F1),
                  iconBg: const Color(0xFFEEF2FF),
                  title: 'Change Password',
                  subtitle: null,
                  onTap: () {},
                ),

                const SizedBox(height: 32),

                // ── Log Out ──
                InkWell(
                  onTap: onLogout,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF3F4F6)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.logout_rounded,
                              size: 18, color: Color(0xFFEF4444)),
                        ),
                        const SizedBox(width: 14),
                        const Text('Log Out',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFEF4444))),
                        const Spacer(),
                        const Icon(Icons.chevron_right_rounded,
                            size: 18, color: Color(0xFFEF4444)),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // ── Delete Account ──
                InkWell(
                  onTap: () => _showDeleteDialog(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF3F4F6)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.delete_outline_rounded,
                              size: 18, color: Color(0xFFEF4444)),
                        ),
                        const SizedBox(width: 14),
                        const Text('Delete Account',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFEF4444))),
                        const Spacer(),
                        const Icon(Icons.chevron_right_rounded,
                            size: 18, color: Color(0xFFEF4444)),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: kBgColor,
          border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kSurfaceColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 16, color: kTextPrimary),
              ),
            ),
            const SizedBox(width: 12),
            const Text('Account Settings',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: kTextPrimary)),
          ],
        ),
      ),
    );
  }

  /// Shows the "Delete Account?" confirmation dialog matching the mockup.
  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Warning icon
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFF59E0B), size: 28),
              ),
              const SizedBox(height: 16),

              const Text('Delete Account?',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: kTextPrimary)),
              const SizedBox(height: 8),

              const Text(
                'This will permanently remove all your listings, bookings, and earnings history. This action cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: kTextSecondary, height: 1.5),
              ),

              const SizedBox(height: 20),

              // Delete button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    // TODO: call API to delete account
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Yes, Delete My Account',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),

              const SizedBox(height: 8),

              // Cancel button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kTextPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: kBorderColor),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Cancel',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAppearanceDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: kSurfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Appearance',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: kTextPrimary)),
              const SizedBox(height: 16),
              const _AppearanceOption(
                title: 'Light Mode',
                icon: Icons.light_mode_outlined,
                mode: ThemeMode.light,
              ),
              const _AppearanceOption(
                title: 'Dark Mode',
                icon: Icons.dark_mode_outlined,
                mode: ThemeMode.dark,
              ),
              const _AppearanceOption(
                title: 'System Default',
                icon: Icons.settings_system_daydream_outlined,
                mode: ThemeMode.system,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  final String title;
  final IconData icon;
  final ThemeMode mode;

  const _AppearanceOption({
    required this.title,
    required this.icon,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (context, currentMode, _) {
        final isSelected = currentMode == mode;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: isSelected ? kPrimaryColor : kTextSecondary),
          title: Text(title, style: TextStyle(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? kPrimaryColor : kTextPrimary,
          )),
          trailing: isSelected ? const Icon(Icons.check, color: kPrimaryColor) : null,
          onTap: () {
            appThemeNotifier.value = mode;
            Navigator.pop(context);
          },
        );
      },
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: kTextPrimary)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!,
                        style: const TextStyle(
                            fontSize: 12, color: kTextSecondary)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: kTextSecondary),
          ],
        ),
      ),
    );
  }
}
