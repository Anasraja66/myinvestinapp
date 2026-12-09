import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/property_card.dart';
import '../../properties/presentation/property_details_screen.dart';
import '../models/ai_analysis_report.dart';

class AiFinderScreen extends StatefulWidget {
  final AppState appState;
  final String initialQuery;

  const AiFinderScreen({
    super.key,
    required this.appState,
    this.initialQuery = '',
  });

  @override
  State<AiFinderScreen> createState() => _AiFinderScreenState();
}

class _AiFinderScreenState extends State<AiFinderScreen> {
  late TextEditingController _ctrl;
  String _choice = 'Buy';
  bool _loading = false;
  AiAnalysisReport? _report;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.isNotEmpty) _analyse();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _analyse() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a UK postcode (e.g. M14 5TQ) or property URL.'),
        ),
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.appState.api.analyzeLinkOrPostcode(q);
      if (mounted) setState(() => _report = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Property Finder')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryPressed],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome, color: AppColors.gold, size: 32),
                SizedBox(height: 10),
                Text(
                  'A clearer picture of a property.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Start with a UK postcode or a Zoopla/Rightmove listing link for valuation, EPC & Land Registry comps.',
                  style: TextStyle(color: Colors.white, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                  value: 'Buy',
                  label: Text('Buy'),
                  icon: Icon(Icons.home_outlined)),
              ButtonSegment(
                  value: 'Rent',
                  label: Text('Rent'),
                  icon: Icon(Icons.key_outlined)),
            ],
            selected: {_choice},
            onSelectionChanged: (v) => setState(() => _choice = v.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'e.g. M14 5TQ, E14 9GE, or Zoopla/Rightmove link...',
              prefixIcon: Icon(Icons.search, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['M14 5TQ', 'E14 9GE', 'L1 0AF', 'M1 1EZ']
                .map(
                  (s) => ActionChip(
                    label: Text(s),
                    backgroundColor: AppColors.surface,
                    onPressed: () {
                      _ctrl.text = s;
                      _analyse();
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loading ? null : _analyse,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Find & Analyse Property ✨'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          if (_report != null) ...[
            const SizedBox(height: 22),
            _buildReport(_report!),
          ],
        ],
      ),
    );
  }

  Widget _buildReport(AiAnalysisReport r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Analysis for ${r.postcode}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => Share.share(
                'MyInvestIn AI Report (${r.postcode})\nEst. Value: £${r.estimatedMarketValue ?? '-'}\nRental Yield: ${r.rentalYieldPct ?? '-'}%\nEPC: ${r.epcRating}\n${r.disclaimer}',
              ),
              icon: const Icon(Icons.ios_share, size: 17),
              label: const Text('Export'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _metricBox(
                'Est. Market Value',
                r.estimatedMarketValue != null
                    ? '£${r.estimatedMarketValue}'
                    : 'N/A',
                AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricBox(
                'Rental Yield',
                r.rentalYieldPct != null ? '${r.rentalYieldPct}%' : 'N/A',
                AppColors.goldDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              _kv('Property Type', r.propertyType),
              _kv('EPC Rating', r.epcRating),
              _kv('Council Tax Band', r.councilTaxBand),
              _kv('Floor Area',
                  r.floorAreaSqm != null ? '${r.floorAreaSqm} sqm' : '-'),
              _kv('Last Sold Price',
                  r.lastSoldPrice != null ? '£${r.lastSoldPrice}' : '-'),
            ],
          ),
        ),
        if (r.comps.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Comparable Sales (HM Land Registry)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          ...r.comps.map(
            (c) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  c.address,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text('${c.type} • ${c.date}'),
                trailing: Text(
                  '£${c.price}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
        if (r.matchedProperties.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Matching Properties on MyInvestIn',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          ...r.matchedProperties.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PropertyCard(
                property: p,
                isSaved: widget.appState.savedIds.contains(p.id),
                onToggleSave: () => widget.appState.toggleSaved(p.id),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PropertyDetailsScreen(
                      appState: widget.appState,
                      property: p,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        if (r.disclaimer.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            r.disclaimer,
            style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
        ],
      ],
    );
  }

  Widget _metricBox(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: AppColors.muted)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
