import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../properties/presentation/property_search_screen.dart';

class EnquiriesScreen extends StatelessWidget {
  final AppState appState;

  const EnquiriesScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final leads = appState.leads;

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: appState.refreshUserCollections,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'My Enquiries',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Track viewing requests and agent replies',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            if (!appState.isAuthenticated)
              EmptyStateCard(
                icon: Icons.lock_outline,
                title: 'Sign in to view your enquiries',
                subtitle:
                    'Your submitted viewing requests and agent responses sync across web & mobile.',
                actionLabel: 'Sign In',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AuthScreen(appState: appState),
                  ),
                ),
              )
            else if (leads.isEmpty)
              EmptyStateCard(
                icon: Icons.chat_bubble_outline,
                title: 'No enquiries yet',
                subtitle:
                    'Tap "Enquire Now" on any property to contact the owner or agent.',
                actionLabel: 'Explore Properties',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PropertySearchScreen(appState: appState),
                  ),
                ),
              )
            else
              ...leads.map(
                (l) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l.propertyTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: l.status == 'replied'
                                    ? AppColors.successBg
                                    : AppColors.primaryTint,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                l.status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: l.status == 'replied'
                                      ? AppColors.success
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.message,
                          style: const TextStyle(
                              color: AppColors.mutedStrong, fontSize: 13),
                        ),
                        if (l.replyText.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.termsStrip,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Agent Reply: ${l.replyText}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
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
      ),
    );
  }
}
