import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../admin/presentation/admin_dashboard_screen.dart';
import '../../agent/presentation/agent_hub_screen.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../properties/presentation/list_property_screen.dart';
import '../../properties/presentation/my_listings_screen.dart';
import 'edit_profile_screen.dart';
import 'email_alerts_screen.dart';
import 'guides_screen.dart';
import 'help_screen.dart';
import 'legal_screen.dart';
import 'subscription_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AppState appState;
  final void Function(int tabIndex) onSwitchTab;

  const ProfileScreen({
    super.key,
    required this.appState,
    required this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    final user = appState.currentUser;
    final unread = appState.notifications.where((n) => !n.isRead).length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryTint,
                child: Text(
                  (user?.name ?? 'G')[0].toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? 'Guest Investor',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    Text(
                      user != null
                          ? '${user.email} • ${user.role.toUpperCase()}'
                          : 'Sign in to sync saved properties & listings',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (appState.isAuthenticated)
                IconButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(appState: appState),
                    ),
                  ),
                  icon:
                      const Icon(Icons.edit_outlined, color: AppColors.navy),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFEAB8), AppColors.goldSoftBg],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium,
                    color: AppColors.goldDark, size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MyInvestIn Premium',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(
                        user?.subscriptionStatus == 'active'
                            ? 'Active plan: ${user!.subscriptionPlan}'
                            : 'Unlock unlimited AI Finder & deal alerts',
                        style: const TextStyle(
                          color: AppColors.mutedStrong,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SubscriptionScreen(appState: appState),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(86, 38),
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Upgrade', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _menuTile(
            Icons.business_center_outlined,
            'Agent & Partner Hub',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AgentHubScreen(appState: appState),
              ),
            ),
          ),
          _menuTile(
            Icons.admin_panel_settings_outlined,
            'Admin Dashboard',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminDashboardScreen(appState: appState),
              ),
            ),
          ),
          _menuTile(
            Icons.chat_bubble_outline,
            'My Enquiries',
            () => onSwitchTab(2),
          ),
          _menuTile(
            Icons.favorite_border,
            'Saved Properties',
            () => onSwitchTab(1),
          ),
          _menuTile(
            Icons.home_work_outlined,
            'My Listings',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MyListingsScreen(appState: appState),
              ),
            ),
          ),
          _menuTile(
            Icons.add_business_outlined,
            'List a Property',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ListPropertyScreen(appState: appState),
              ),
            ),
          ),
          _menuTile(
            Icons.workspace_premium_outlined,
            'Subscription Plans',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SubscriptionScreen(appState: appState),
              ),
            ),
          ),
          _menuTile(
            Icons.notifications_none,
            'Notifications',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NotificationsScreen(appState: appState),
              ),
            ),
            badge: unread > 0 ? '$unread' : null,
          ),
          _menuTile(
            Icons.mark_email_read_outlined,
            'Daily Property Emails',
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EmailAlertsScreen(appState: appState),
              ),
            ),
          ),
          if (appState.isAuthenticated)
            _menuTile(
              Icons.manage_accounts_outlined,
              'Edit Profile & Agency Details',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(appState: appState),
                ),
              ),
            ),
          _menuTile(
            Icons.menu_book_outlined,
            'UK Property Guides',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GuidesScreen()),
            ),
          ),
          _menuTile(
            Icons.policy_outlined,
            'Terms, Privacy & Cookies',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LegalScreen()),
            ),
          ),
          _menuTile(
            Icons.help_outline,
            'Help & Support',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpScreen()),
            ),
          ),
          const SizedBox(height: 12),
          if (appState.isAuthenticated) ...[
            TextButton.icon(
              onPressed: () async {
                await appState.logout();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AuthScreen(appState: appState),
                  ),
                  (_) => false,
                );
              },
              icon: const Icon(Icons.logout, color: AppColors.danger),
              label: const Text(
                'Log out',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => EditProfileScreen.showDeleteAccountDialog(
                context,
                appState,
              ),
              icon: const Icon(Icons.delete_outline,
                  color: AppColors.muted, size: 18),
              label: const Text(
                'Delete Account',
                style: TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ]
          else
            ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AuthScreen(appState: appState),
                ),
              ),
              child: const Text('Log in / Create Account'),
            ),
        ],
      ),
    );
  }

  Widget _menuTile(IconData icon, String title, VoidCallback onTap,
      {String? badge}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.navy,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge != null)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
