import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class LegalScreen extends StatefulWidget {
  final int initialTab;

  const LegalScreen({super.key, this.initialTab = 0});

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  late int _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.trackBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _tabBtn('Terms', 0),
                _tabBtn('Privacy', 1),
                _tabBtn('Cookies', 2),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _contentFor(_tab),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBtn(String label, int idx) {
    final active = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? Colors.white : AppColors.tabMuted,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _contentFor(int tab) {
    if (tab == 0) {
      return const [
        Text(
          'Terms & Conditions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 8),
        Text(
          'Last updated: 29 October 2026\n\n'
          '1. Platform Role: MyInvestIn provides property search, listing tools, and automated valuation data for UK and international properties.\n\n'
          '2. Non-RICS Disclaimer: AI Property Finder estimates, yield metrics, and mortgage/SDLT calculators are for informational guidance only and do not constitute regulated financial advice or a formal RICS valuation.\n\n'
          '3. Listing Accuracy: Owners and estate agents confirm they hold legal authority or ownership proof for submitted listings.',
          style: TextStyle(color: AppColors.mutedStrong, height: 1.55),
        ),
      ];
    }
    if (tab == 1) {
      return const [
        Text(
          'Privacy Policy (UK GDPR)',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 8),
        Text(
          'Processed in accordance with UK GDPR and the Data Protection Act 2018.\n\n'
          '• Account & Enquiry Data: Used solely to authenticate your account, manage saved listings, and deliver enquiries to listing partners.\n\n'
          '• Verification Documents: Proof of ownership and Authority-to-Act files are stored privately for staff moderation and are never shown publicly.\n\n'
          '• Payments & Infrastructure: Billing is processed via Stripe / App Store / Google Play; support requests can be sent to support@myinvestin.co.uk.',
          style: TextStyle(color: AppColors.mutedStrong, height: 1.55),
        ),
      ];
    }
    return const [
      Text(
        'Cookie & Local Storage Policy',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      SizedBox(height: 8),
      Text(
        '• Essential Storage: Used for authentication session tokens, saved properties, and local listing drafts.\n\n'
        '• Analytics Storage: Optional usage analytics are only activated with user consent.',
        style: TextStyle(color: AppColors.mutedStrong, height: 1.55),
      ),
    ];
  }
}
