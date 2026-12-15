import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../properties/models/property_item.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AppState appState;

  const AdminDashboardScreen({super.key, required this.appState});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _overview = const {};
  List<PropertyItem> _properties = const [];
  List<Map<String, dynamic>> _users = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.appState.isAuthenticated ||
        widget.appState.currentUser?.role != 'admin') {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.appState.api.fetchAdminOverview(),
        widget.appState.api.fetchAdminProperties(),
        widget.appState.api.fetchAdminUsers(),
      ]);
      if (mounted) {
        setState(() {
          _overview = results[0] as Map<String, dynamic>;
          _properties = results[1] as List<PropertyItem>;
          _users = results[2] as List<Map<String, dynamic>>;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.appState.currentUser?.role == 'admin';
    final adminWebUrl =
        '${widget.appState.api.baseUrl.replaceAll(RegExp(r'/$'), '')}/admin';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          TextButton.icon(
            onPressed: () => launchUrl(
              Uri.parse(adminWebUrl),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Web Portal'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!isAdmin)
              EmptyStateCard(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Admin Credentials Required',
                subtitle:
                    'Sign in with admin@myinvestin.co.uk / Admin2026! or open the Web Admin Portal ($adminWebUrl).',
                actionLabel: 'Sign In as Admin',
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
            else if (_error != null)
              EmptyStateCard(
                icon: Icons.error_outline,
                title: 'Could not load admin metrics',
                subtitle: _error!,
                actionLabel: 'Retry',
                onAction: _load,
              )
            else ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: [
                  _kpi('Total Users', '${_overview['total_users'] ?? 0}'),
                  _kpi('Live Properties',
                      '${_overview['live_properties'] ?? 0}'),
                  _kpi('Pending Review',
                      '${_overview['pending_properties'] ?? 0}'),
                  _kpi('Total Enquiries',
                      '${_overview['total_inquiries'] ?? 0}'),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final res = await widget.appState.api
                        .triggerAdminDailyDigests();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Daily digests — Processed: ${res['processed']}, Sent: ${res['sent']}, No SMTP: ${res['skipped_no_smtp']}',
                        ),
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                },
                icon: const Icon(Icons.mark_email_read_outlined),
                label: const Text('Send Daily Property Alert Emails'),
              ),
              const SizedBox(height: 20),
              const Text(
                'Property Approvals',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              ..._properties.map(
                (p) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      p.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      '${p.city} • ${p.formattedPrice} • ${p.isApproved ? 'Live' : 'Pending Review'}',
                    ),
                    trailing: Switch(
                      value: p.isApproved,
                      activeThumbColor: AppColors.primary,
                      onChanged: (val) async {
                        await widget.appState.api.updateAdminPropertyApproval(
                          p.id,
                          isApproved: val,
                        );
                        await widget.appState.refreshProperties();
                        await _load();
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Agent & Owner Verification',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              ..._users
                  .where((u) => u['role'] != 'admin')
                  .map(
                    (u) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(
                          '${u['name'] ?? ''} (${'${u['role'] ?? ''}'.toUpperCase()})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text('${u['email'] ?? ''}'),
                        trailing: TextButton(
                          onPressed: () async {
                            final current = u['agent_verified'] == true;
                            await widget.appState.api
                                .verifyAdminUser('${u['id']}', !current);
                            await _load();
                          },
                          child: Text(
                            u['agent_verified'] == true ? 'Verified ✓' : 'Verify',
                            style: TextStyle(
                              color: u['agent_verified'] == true
                                  ? AppColors.success
                                  : AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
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

  Widget _kpi(String label, String val) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            val,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
