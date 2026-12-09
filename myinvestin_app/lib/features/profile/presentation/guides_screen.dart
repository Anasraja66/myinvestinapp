import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class _GuideArticle {
  final String topic;
  final String title;
  final String readTime;
  final String summary;
  final List<String> points;

  const _GuideArticle({
    required this.topic,
    required this.title,
    required this.readTime,
    required this.summary,
    required this.points,
  });
}

class GuidesScreen extends StatefulWidget {
  const GuidesScreen({super.key});

  @override
  State<GuidesScreen> createState() => _GuidesScreenState();
}

class _GuidesScreenState extends State<GuidesScreen> {
  String _topic = 'All';
  final _searchCtrl = TextEditingController();

  static const _articles = [
    _GuideArticle(
      topic: 'Valuation',
      title: 'Checking a Below Market Value claim',
      readTime: '4 min read',
      summary:
          'How UK property investors verify BMV discounts using HM Land Registry sold prices instead of asking-price marketing.',
      points: [
        'Compare at least 3 recent completed sales (HM Land Registry Price Paid) on the same street or postcode within 6–12 months.',
        'Adjust for floor area (price per m² / sq ft), condition, and whether comparable homes were freehold vs leasehold.',
        'Factor in refurbishment costs, SDLT surcharge (if additional property), and legal fees before calculating true equity.',
        'Automated AI estimates guide early screening and do not replace a RICS Red Book survey.',
      ],
    ),
    _GuideArticle(
      topic: 'Rental costs',
      title: 'Rental yield and running costs',
      readTime: '5 min read',
      summary:
          'Understanding the gap between headline gross yield and net cashflow after UK landlord running costs.',
      points: [
        'Gross Yield = (Annual Rent ÷ Purchase Price) × 100.',
        'Net Yield deducts letting/management fees (typically 8%–12%), service charge, ground rent, buildings insurance, and void allowance.',
        'Check EPC rating (minimum E, with upcoming UK efficiency targets) and local Article 4 / HMO licensing rules.',
        'Stress-test mortgage interest rates at +1.5% above initial product rates.',
      ],
    ),
    _GuideArticle(
      topic: 'Tenure',
      title: 'Tenure checks before buying',
      readTime: '4 min read',
      summary:
          'Essential UK Freehold, Leasehold, and Share of Freehold checks before paying reservation fees or instructing solicitors.',
      points: [
        'Check remaining lease years — leases below 80 years incur marriage value and can restrict mortgage lending.',
        'Verify annual ground rent escalation clauses and recent service charge accounts / sinking fund reserves.',
        'Confirm rights of way, restrictive covenants, and building safety certificates (EWS1 where applicable).',
      ],
    ),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _articles.where((a) {
      final topicOk = _topic == 'All' || a.topic == _topic;
      final qOk = q.isEmpty ||
          a.title.toLowerCase().contains(q) ||
          a.summary.toLowerCase().contains(q);
      return topicOk && qOk;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('UK Property Guides')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search guides...',
              prefixIcon: Icon(Icons.search, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: ['All', 'Valuation', 'Rental costs', 'Tenure']
                .map(
                  (t) => ChoiceChip(
                    label: Text(t),
                    selected: _topic == t,
                    selectedColor: AppColors.primaryTint,
                    onSelected: (_) => setState(() => _topic = t),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          ...filtered.map(
            (a) => Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _openArticle(a),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryTint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              a.topic,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            a.readTime,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 11.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        a.title,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.summary,
                        style: const TextStyle(
                          color: AppColors.mutedStrong,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openArticle(_GuideArticle a) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(22),
          children: [
            Text(
              a.topic.toUpperCase(),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              a.title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              a.summary,
              style: const TextStyle(
                color: AppColors.mutedStrong,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            ...a.points.map(
              (pt) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        pt,
                        style: const TextStyle(
                          color: AppColors.navy,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
