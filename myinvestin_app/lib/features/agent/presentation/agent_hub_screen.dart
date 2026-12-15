import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../enquiries/models/inquiry_lead.dart';
import '../../profile/presentation/subscription_screen.dart';
import '../../properties/models/property_item.dart';
import '../../properties/presentation/list_property_screen.dart';
import '../../properties/presentation/my_listings_screen.dart';

class AgentHubScreen extends StatefulWidget {
  final AppState appState;

  const AgentHubScreen({super.key, required this.appState});

  @override
  State<AgentHubScreen> createState() => _AgentHubScreenState();
}

class _AgentHubScreenState extends State<AgentHubScreen> {
  bool _loading = true;
  List<PropertyItem> _listings = [];
  List<InquiryLead> _leads = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.appState.isAuthenticated) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.appState.api.fetchMyListings(),
        widget.appState.api.fetchMyLeads(),
      ]);
      if (mounted) {
        setState(() {
          _listings = results[0] as List<PropertyItem>;
          _leads = results[1] as List<InquiryLead>;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    final isPartner = user?.role == 'agent' || user?.role == 'owner' || user?.role == 'admin';

    return Scaffold(
      appBar: AppBar(title: const Text('Agent & Partner Hub')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryPressed],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.business_center_rounded,
                          color: AppColors.gold, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          user != null
                              ? '${user.name} (${user.role.toUpperCase()})'
                              : 'Estate Agents & Property Owners',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isPartner
                        ? 'Manage your UK/Dubai portfolio, upload Authority-to-Act docs, and reply to buyer enquiries.'
                        : 'Sign in with an Estate Agent or Owner account (or switch plans) to manage listings & incoming leads.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!widget.appState.isAuthenticated)
              EmptyStateCard(
                icon: Icons.badge_outlined,
                title: 'Sign in as an Agent or Owner',
                subtitle:
                    'Sign in with your Estate Agent or Owner account to manage property listings, KYC verification docs, and buyer enquiries.',
                actionLabel: 'Go to Sign In',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AuthScreen(appState: widget.appState),
                  ),
                ),
              )
            else if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _kpi(
                      'My Listings',
                      '${_listings.length}',
                      Icons.home_work_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _kpi(
                      'Buyer Leads',
                      '${_leads.length}',
                      Icons.mark_chat_unread_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ListPropertyScreen(appState: widget.appState),
                        ),
                      ).then((_) => _load()),
                      icon: const Icon(Icons.add_home_work_outlined, size: 18),
                      label: const Text('List Property'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              MyListingsScreen(appState: widget.appState),
                        ),
                      ),
                      icon: const Icon(Icons.list_alt, size: 18),
                      label: const Text('All Listings'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        SubscriptionScreen(appState: widget.appState),
                  ),
                ),
                icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                label: const Text('Agent Growth Plans & Verification'),
              ),
              const SizedBox(height: 22),
              const Text(
                'Incoming Buyer Enquiries',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              if (_leads.isEmpty)
                const EmptyStateCard(
                  icon: Icons.inbox_outlined,
                  title: 'No buyer leads yet',
                  subtitle:
                      'Enquiries submitted on your listings will appear here for instant reply.',
                )
              else
                ..._leads.map(
                  (lead) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${lead.buyerName} • ${lead.propertyTitle}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: lead.status == 'replied'
                                      ? AppColors.successBg
                                      : AppColors.goldTint,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  lead.status.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: lead.status == 'replied'
                                        ? AppColors.success
                                        : AppColors.goldDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lead.message,
                            style: const TextStyle(
                              color: AppColors.mutedStrong,
                              fontSize: 13,
                            ),
                          ),
                          if (lead.replyText.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Your Reply: ${lead.replyText}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _openReplyDialog(lead),
                              icon: const Icon(Icons.reply, size: 17),
                              label: Text(
                                lead.replyText.isEmpty
                                    ? 'Reply to Buyer'
                                    : 'Update Reply',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _kpi(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primaryTint,
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navy,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openReplyDialog(InquiryLead lead) {
    final ctrl = TextEditingController(text: lead.replyText);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reply to ${lead.buyerName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Share available viewing slots or investment pack...',
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                if (ctrl.text.trim().length < 2) return;
                try {
                  await widget.appState.api
                      .replyToLead(lead.leadId, ctrl.text.trim());
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  await _load();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
              child: const Text('Send Reply'),
            ),
          ],
        ),
      ),
    );
  }
}
