import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../auth/presentation/auth_screen.dart';

class EmailAlertsScreen extends StatefulWidget {
  final AppState appState;

  const EmailAlertsScreen({super.key, required this.appState});

  @override
  State<EmailAlertsScreen> createState() => _EmailAlertsScreenState();
}

class _EmailAlertsScreenState extends State<EmailAlertsScreen> {
  static const _cities = [
    'All UK & Dubai',
    'London',
    'Manchester',
    'Liverpool',
    'Birmingham',
    'Dubai',
  ];

  bool _loading = true;
  bool _saving = false;
  bool _sendingSample = false;

  String _city = 'London';
  String _intent = 'sale';
  double? _maxPrice;
  int _minBeds = 0;
  bool _dailyEnabled = true;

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
    try {
      final pref = await widget.appState.api.fetchAlertPreferences();
      if (!mounted) return;
      final fetchedCity = '${pref['city'] ?? 'London'}';
      setState(() {
        _city = _cities.contains(fetchedCity) ? fetchedCity : 'London';
        _intent = '${pref['listing_intent'] ?? 'sale'}';
        _maxPrice = (pref['max_price'] as num?)?.toDouble();
        _minBeds = (pref['min_bedrooms'] as num?)?.toInt() ?? 0;
        _dailyEnabled = pref['frequency'] != 'off';
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.appState.api.updateAlertPreferences(
        city: _city,
        listingIntent: _intent,
        maxPrice: _maxPrice,
        minBedrooms: _minBeds,
        frequency: _dailyEnabled ? 'daily' : 'off',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _dailyEnabled
                ? 'Daily Gmail alerts saved for $_city!'
                : 'Daily email alerts paused.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendSample() async {
    setState(() => _sendingSample = true);
    try {
      await widget.appState.api.updateAlertPreferences(
        city: _city,
        listingIntent: _intent,
        maxPrice: _maxPrice,
        minBedrooms: _minBeds,
        frequency: _dailyEnabled ? 'daily' : 'off',
      );
      final res = await widget.appState.api.sendTestPropertyAlert();
      if (!mounted) return;
      final sent = res['sent'] == true;
      final status = '${res['status'] ?? ''}';
      final count = res['matched_count'] ?? 0;
      final msg = sent
          ? 'Email with $count matching properties sent to ${res['to_email']}!'
          : (status == 'skipped_no_smtp'
              ? 'Matched $count properties. Add SMTP_* env vars on backend to send live Gmail emails.'
              : 'No matching properties found for these filters.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _sendingSample = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Property Emails')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : !widget.appState.isAuthenticated
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.mark_email_read_outlined,
                    title: 'Sign in for daily property emails',
                    subtitle:
                        'Receive login security alerts and daily matching UK & Dubai property digests straight in Gmail.',
                    actionLabel: 'Sign In',
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AuthScreen(appState: widget.appState),
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mark_email_unread_outlined,
                              color: AppColors.primary, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.email ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Login security notices & daily matching properties are sent here.',
                                  style: TextStyle(
                                    color: AppColors.mutedStrong,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Daily Property Match Digest',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: AppColors.navy),
                      ),
                      subtitle: const Text(
                        'Receive one clean digest per day with newly matched listings.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                      ),
                      value: _dailyEnabled,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setState(() => _dailyEnabled = v),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _city,
                      decoration:
                          const InputDecoration(labelText: 'Preferred Location'),
                      items: _cities
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _city = v ?? 'London'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _intent,
                      decoration:
                          const InputDecoration(labelText: 'Listing Type'),
                      items: const [
                        DropdownMenuItem(value: 'sale', child: Text('For Sale (Buy)')),
                        DropdownMenuItem(value: 'rent', child: Text('To Rent')),
                        DropdownMenuItem(value: 'all', child: Text('Both Buy & Rent')),
                      ],
                      onChanged: (v) => setState(() => _intent = v ?? 'sale'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: _minBeds,
                      decoration:
                          const InputDecoration(labelText: 'Minimum Bedrooms'),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Any bedrooms')),
                        DropdownMenuItem(value: 1, child: Text('1+ Bedrooms')),
                        DropdownMenuItem(value: 2, child: Text('2+ Bedrooms')),
                        DropdownMenuItem(value: 3, child: Text('3+ Bedrooms')),
                        DropdownMenuItem(value: 4, child: Text('4+ Bedrooms')),
                      ],
                      onChanged: (v) => setState(() => _minBeds = v ?? 0),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<double?>(
                      initialValue: _maxPrice,
                      decoration:
                          const InputDecoration(labelText: 'Max Budget (Optional)'),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('No max limit')),
                        DropdownMenuItem(value: 250000, child: Text('Up to 250,000')),
                        DropdownMenuItem(value: 500000, child: Text('Up to 500,000')),
                        DropdownMenuItem(value: 1000000, child: Text('Up to 1,000,000')),
                      ],
                      onChanged: (v) => setState(() => _maxPrice = v),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Saving...' : 'Save Alert Preferences'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _sendingSample ? null : _sendSample,
                      icon: const Icon(Icons.send_outlined),
                      label: Text(_sendingSample
                          ? 'Sending...'
                          : 'Send Sample Digest Email Now'),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Gmail Primary Tip: Login emails arrive in Primary automatically. If your first daily property alert lands in Updates or Promotions, move it once to Primary and click "Yes" when Gmail asks to keep future alerts there.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
    );
  }
}
