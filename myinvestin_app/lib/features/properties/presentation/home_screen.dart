import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/network_image_box.dart';
import '../../../core/widgets/property_card.dart';
import '../../../core/widgets/section_heading.dart';
import '../../agent/presentation/agent_hub_screen.dart';
import '../../ai_finder/presentation/ai_finder_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../models/property_item.dart';
import 'list_property_screen.dart';
import 'map_explorer_screen.dart';
import 'property_details_screen.dart';
import 'property_search_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState appState;

  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _intent = 'sale';
  String _market = 'all'; // 'all' | 'uk' | 'dubai'

  bool _matchesMarket(PropertyItem p) {
    final isDubai = p.city.toLowerCase().contains('dubai') ||
        p.area.toLowerCase().contains('dubai');
    if (_market == 'dubai') return isDubai;
    if (_market == 'uk') return !isDubai;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    final firstName = (user?.name ?? 'Investor').split(' ').first;
    final filtered = widget.appState.allProperties
        .where((p) => p.listingIntent == _intent && _matchesMarket(p))
        .toList();
    final unreadCount =
        widget.appState.notifications.where((n) => !n.isRead).length;

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: widget.appState.refreshProperties,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, $firstName 👋',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Find your next UK & Dubai property',
                        style: TextStyle(color: AppColors.muted, fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
                Stack(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              NotificationsScreen(appState: widget.appState),
                        ),
                      ),
                      icon: const Icon(Icons.notifications_none_rounded,
                          color: AppColors.navy, size: 27),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 9,
                        top: 9,
                        child: CircleAvatar(
                          radius: 7,
                          backgroundColor: AppColors.gold,
                          child: Text(
                            '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.trackBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _intentPill(
                      icon: Icons.home_work_outlined,
                      label: 'Buy',
                      active: _intent == 'sale',
                      onTap: () => setState(() => _intent = 'sale'),
                    ),
                  ),
                  Expanded(
                    child: _intentPill(
                      icon: Icons.key_outlined,
                      label: 'Rent',
                      active: _intent == 'rent',
                      onTap: () => setState(() => _intent = 'rent'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.trackBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _marketPill(
                      label: 'All',
                      active: _market == 'all',
                      onTap: () => setState(() => _market = 'all'),
                    ),
                  ),
                  Expanded(
                    child: _marketPill(
                      label: '🇬🇧 UK',
                      active: _market == 'uk',
                      onTap: () => setState(() => _market = 'uk'),
                    ),
                  ),
                  Expanded(
                    child: _marketPill(
                      label: '🇦🇪 Dubai',
                      active: _market == 'dubai',
                      onTap: () => setState(() => _market = 'dubai'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _openSearch(
                intent: _intent,
                initialCity: _market == 'dubai' ? 'Dubai' : '',
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: AppColors.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Search by city or postcode...',
                        style: TextStyle(color: AppColors.muted, fontSize: 14),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MapExplorerScreen(
                            appState: widget.appState,
                            properties: filtered,
                            initialIntent: _intent,
                          ),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.map_outlined,
                                color: AppColors.primary, size: 17),
                            SizedBox(width: 4),
                            Text(
                              'Map',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.tune, color: AppColors.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AiFinderScreen(appState: widget.appState),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryPressed],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -10,
                      bottom: -16,
                      child: Icon(
                        Icons.auto_awesome,
                        size: 112,
                        color: AppColors.gold.withValues(alpha: 0.22),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'AI VALUATION',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'AI Property Finder',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const SizedBox(
                          width: 240,
                          child: Text(
                            'Enter a UK postcode or listing link for instant comps, EPC & yield estimates.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 9),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Text(
                            'Try AI Finder  →',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _quickTile(
                  Icons.home_work_outlined,
                  'Buy',
                  () => _openSearch(intent: 'sale'),
                ),
                const SizedBox(width: 9),
                _quickTile(
                  Icons.key_outlined,
                  'Rent',
                  () => _openSearch(intent: 'rent'),
                ),
                const SizedBox(width: 9),
                _quickTile(
                  Icons.business_center_outlined,
                  'Agent Hub',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AgentHubScreen(appState: widget.appState),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                _quickTile(
                  Icons.add_home_work_outlined,
                  'List',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ListPropertyScreen(appState: widget.appState),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionHeading(
              title: _market == 'dubai'
                  ? 'Explore Dubai'
                  : _market == 'uk'
                      ? 'Explore the UK'
                      : 'Popular Locations',
              action: 'See all',
              onTap: () => _openSearch(
                intent: _intent,
                initialCity: _market == 'dubai' ? 'Dubai' : '',
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 112,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _market == 'dubai'
                    ? [
                        _cityCard(
                          'Dubai Marina',
                          'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=600',
                          searchQuery: 'Dubai',
                        ),
                        _cityCard(
                          'Downtown Dubai',
                          'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?w=600',
                          searchQuery: 'Dubai',
                        ),
                        _cityCard(
                          'JLT Dubai',
                          'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=600',
                          searchQuery: 'Dubai',
                        ),
                      ]
                    : [
                        _cityCard(
                          'London',
                          'https://images.unsplash.com/photo-1513635269975-59663e0ac1ad?w=600',
                        ),
                        _cityCard(
                          'Manchester',
                          'https://images.unsplash.com/photo-1515586838455-8f8f940d6853?w=600',
                        ),
                        _cityCard(
                          'Birmingham',
                          'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=600',
                        ),
                        _cityCard(
                          'Liverpool',
                          'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?w=600',
                        ),
                        if (_market == 'all')
                          _cityCard(
                            'Dubai',
                            'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?w=600',
                          ),
                      ],
              ),
            ),
            const SizedBox(height: 22),
            SectionHeading(
              title: _market == 'dubai'
                  ? (_intent == 'sale'
                      ? 'Dubai Properties for Sale'
                      : 'Dubai Properties to Rent')
                  : _market == 'uk'
                      ? (_intent == 'sale'
                          ? 'UK Properties for Sale'
                          : 'UK Properties to Rent')
                      : (_intent == 'sale'
                          ? 'Featured Properties for Sale'
                          : 'Latest Properties to Rent'),
              action: 'View all',
              onTap: () => _openSearch(
                intent: _intent,
                initialCity: _market == 'dubai' ? 'Dubai' : '',
              ),
            ),
            const SizedBox(height: 10),
            if (widget.appState.isLoadingProperties)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (widget.appState.propertyError != null)
              EmptyStateCard(
                icon: Icons.cloud_off_rounded,
                title: 'Unable to load properties',
                subtitle:
                    'Please check your internet connection and pull down to try again.',
                actionLabel: 'Retry',
                onAction: widget.appState.refreshProperties,
              )
            else if (filtered.isEmpty)
              EmptyStateCard(
                icon: Icons.home_work_outlined,
                title: 'No $_intent listings loaded',
                subtitle: 'Try refreshing or opening the full search filter.',
                actionLabel: 'Explore all',
                onAction: () => _openSearch(intent: _intent),
              )
            else
              ...filtered.take(5).map(
                    (p) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: PropertyCard(
                        property: p,
                        isSaved: widget.appState.savedIds.contains(p.id),
                        onToggleSave: () => widget.appState.toggleSaved(p.id),
                        onTap: () => _openDetails(p),
                        onQuickAnalysis: () => _showQuickAnalysis(p),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _marketPill({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.navy : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : AppColors.tabMuted,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  Widget _intentPill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 17, color: active ? Colors.white : AppColors.tabMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : AppColors.tabMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickTile(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 23),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cityCard(String name, String imageUrl, {String? searchQuery}) {
    return GestureDetector(
      onTap: () => _openSearch(intent: _intent, initialCity: searchQuery ?? name),
      child: Container(
        width: 112,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              NetworkImageBox(url: imageUrl, height: 112, radius: 16),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.navy.withValues(alpha: 0.78),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSearch({required String intent, String initialCity = ''}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PropertySearchScreen(
          appState: widget.appState,
          initialIntent: intent,
          initialCity: initialCity,
        ),
      ),
    );
  }

  void _openDetails(PropertyItem property) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PropertyDetailsScreen(
          appState: widget.appState,
          property: property,
        ),
      ),
    );
  }

  void _showQuickAnalysis(PropertyItem p) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            _metricRow('Asking Price', p.formattedPrice),
            _metricRow(
              'Market Estimate',
              p.estPrice != null ? '£${p.estPrice!.round()}' : 'Run AI Finder',
            ),
            _metricRow(
              'Estimated Rent',
              p.estimatedRent != null
                  ? '£${p.estimatedRent!.round()} / mo'
                  : 'N/A',
            ),
            _metricRow(
              'Gross Yield',
              p.grossYield != null
                  ? '${p.grossYield!.toStringAsFixed(1)}%'
                  : 'N/A',
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AiFinderScreen(
                      appState: widget.appState,
                      initialQuery: p.postcode.isNotEmpty ? p.postcode : p.city,
                    ),
                  ),
                );
              },
              child: const Text('Run Full AI Postcode Analysis'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}
