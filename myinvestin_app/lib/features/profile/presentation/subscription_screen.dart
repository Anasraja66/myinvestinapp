import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/auth_screen.dart';
import '../models/subscription_plan.dart';

class SubscriptionScreen extends StatefulWidget {
  final AppState appState;

  const SubscriptionScreen({super.key, required this.appState});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  String _roleTab = 'investor';
  int _selected = 1;
  bool _loading = true;
  List<SubscriptionPlan> _plans = const [];

  static const _fallbackPlans = [
    SubscriptionPlan(
      id: 'starter',
      name: 'Starter',
      roleTarget: 'investor',
      amountPence: 1000,
      currency: 'gbp',
      interval: 'month',
      subtitle: 'Perfect for investors',
      features: ['Unlimited browsing', '5 AI Finder reports/mo', 'Calculators'],
    ),
    SubscriptionPlan(
      id: 'business',
      name: 'Business',
      roleTarget: 'investor',
      amountPence: 2900,
      currency: 'gbp',
      interval: 'month',
      badge: 'Most Popular',
      subtitle: 'Most popular',
      features: [
        'Unlimited AI Property Finder',
        'BMV & price drop alerts',
        'HM Land Registry comparables',
        'Priority support',
      ],
    ),
    SubscriptionPlan(
      id: 'pro',
      name: 'Pro',
      roleTarget: 'investor',
      amountPence: 4900,
      currency: 'gbp',
      interval: 'month',
      subtitle: 'For serious investors',
      features: [
        'Everything in Business',
        'Off-market sourcing feed',
        'PDF & CSV exports',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final fetched = await widget.appState.api.fetchSubscriptionCatalog();
      if (mounted) {
        setState(() {
          _plans = fetched.isNotEmpty ? fetched : _fallbackPlans;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _plans = _fallbackPlans;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visiblePlans = _plans
        .where((p) => _roleTab == 'agent'
            ? p.roleTarget == 'agent' || p.id == 'pro'
            : p.roleTarget != 'agent')
        .toList();
    final safeIdx =
        _selected.clamp(0, visiblePlans.isEmpty ? 0 : visiblePlans.length - 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Subscription Plans')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Choose a plan that suits you',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'investor', label: Text('Investor')),
                    ButtonSegment(value: 'agent', label: Text('Agent')),
                  ],
                  selected: {_roleTab},
                  onSelectionChanged: (v) => setState(() {
                    _roleTab = v.first;
                    _selected = 0;
                  }),
                ),
                const SizedBox(height: 18),
                ...visiblePlans.asMap().entries.map((entry) {
                  final i = entry.key;
                  final plan = entry.value;
                  final active = i == safeIdx;
                  return GestureDetector(
                    onTap: () => setState(() => _selected = i),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color:
                            active ? AppColors.primaryTint : AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color:
                              active ? AppColors.primary : AppColors.cardBorder,
                          width: active ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                active
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          plan.name,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                        if (plan.badge != null) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppColors.gold,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              plan.badge!,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      plan.subtitle,
                                      style: const TextStyle(
                                          color: AppColors.muted, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                plan.formattedPrice,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...plan.features.map(
                            (f) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle,
                                      size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(f,
                                      style: const TextStyle(fontSize: 12.5)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: visiblePlans.isEmpty
                      ? null
                      : () => _upgrade(visiblePlans[safeIdx]),
                  child: Text(
                    visiblePlans.isEmpty
                        ? 'Unavailable'
                        : 'Upgrade Now (${visiblePlans[safeIdx].name})',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Note: For Apple App Store & Google Play Store production builds, connect Apple StoreKit / Google Play Billing for in-app digital subscriptions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
              ],
            ),
    );
  }

  Future<void> _upgrade(SubscriptionPlan plan) async {
    if (!widget.appState.isAuthenticated) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AuthScreen(appState: widget.appState),
        ),
      );
      return;
    }
    try {
      final url = await widget.appState.api.createStripeCheckout(plan.id);
      if (!mounted) return;
      if (url.startsWith('http')) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Billing checkout is not configured yet (add STRIPE_SECRET_KEY or Store IAP).',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}
