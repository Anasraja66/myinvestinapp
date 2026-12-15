import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/property_card.dart';
import '../models/property_item.dart';
import 'map_explorer_screen.dart';
import 'property_details_screen.dart';

class PropertySearchScreen extends StatefulWidget {
  final AppState appState;
  final String initialIntent;
  final String initialCity;

  const PropertySearchScreen({
    super.key,
    required this.appState,
    this.initialIntent = 'sale',
    this.initialCity = '',
  });

  @override
  State<PropertySearchScreen> createState() => _PropertySearchScreenState();
}

class _PropertySearchScreenState extends State<PropertySearchScreen> {
  late String _intent;
  late TextEditingController _cityCtrl;
  String _propertyType = 'All';
  int _minBeds = 0;
  double? _maxPrice;
  String _sortBy = 'newest';
  bool _loading = false;
  List<PropertyItem> _results = [];

  @override
  void initState() {
    super.initState();
    _intent = widget.initialIntent;
    _cityCtrl = TextEditingController(text: widget.initialCity);
    _fetch();
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final res = await widget.appState.api.fetchProperties(
        listingIntent: _intent,
        city: _cityCtrl.text.trim(),
        propertyType: _propertyType,
        minBedrooms: _minBeds > 0 ? _minBeds : null,
        maxPrice: _maxPrice,
        sortBy: _sortBy,
        limit: 30,
      );
      if (mounted) setState(() => _results = res.items);
    } catch (_) {
      if (mounted) {
        setState(() {
          _results = widget.appState.allProperties
              .where((p) => p.listingIntent == _intent)
              .toList();
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSearchAlert() async {
    if (!widget.appState.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Sign in to receive daily email alerts for this search.')),
      );
      return;
    }
    final city = _cityCtrl.text.trim().isEmpty
        ? 'All UK & Dubai'
        : _cityCtrl.text.trim();
    try {
      await widget.appState.api.updateAlertPreferences(
        city: city,
        listingIntent: _intent,
        maxPrice: _maxPrice,
        minBedrooms: _minBeds,
        frequency: 'daily',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Daily email alert saved for $city!')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _intent == 'sale' ? 'Properties for sale' : 'Properties to rent',
        ),
        actions: [
          IconButton(
            onPressed: _saveSearchAlert,
            icon: const Icon(Icons.notification_add_outlined,
                color: AppColors.primary),
            tooltip: 'Save Daily Email Alert',
          ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MapExplorerScreen(
                  appState: widget.appState,
                  properties: _results,
                  initialIntent: _intent,
                ),
              ),
            ),
            icon: const Icon(Icons.map_outlined, color: AppColors.primary),
            tooltip: 'Map View',
          ),
          IconButton(
            onPressed: _openFilters,
            icon: const Icon(Icons.tune, color: AppColors.primary),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _cityCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _fetch(),
                  decoration: InputDecoration(
                    hintText: 'City or UK postcode (e.g. Manchester, M14)',
                    prefixIcon: const Icon(Icons.location_on_outlined,
                        color: AppColors.primary),
                    suffixIcon: _cityCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _cityCtrl.clear();
                              _fetch();
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _chip(
                      _intent == 'sale' ? 'Buy' : 'Rent',
                      true,
                      () {
                        setState(
                            () => _intent = _intent == 'sale' ? 'rent' : 'sale');
                        _fetch();
                      },
                    ),
                    _chip(
                      _maxPrice != null
                          ? 'Up to £${(_maxPrice! / 1000).round()}k'
                          : 'Price',
                      _maxPrice != null,
                      _openFilters,
                    ),
                    _chip(
                      _minBeds > 0 ? '$_minBeds+ Beds' : 'Bedrooms',
                      _minBeds > 0,
                      _openFilters,
                    ),
                    _chip(
                      _propertyType == 'All' ? 'Type' : _propertyType,
                      _propertyType != 'All',
                      _openFilters,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      '${_results.length} properties found',
                      style: const TextStyle(
                        color: AppColors.mutedStrong,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<String>(
                      value: _sortBy,
                      underline: const SizedBox.shrink(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'newest', child: Text('Sort: Newest')),
                        DropdownMenuItem(
                            value: 'lowest_price', child: Text('Lowest price')),
                        DropdownMenuItem(
                            value: 'highest_price',
                            child: Text('Highest price')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _sortBy = v);
                          _fetch();
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _results.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          EmptyStateCard(
                            icon: Icons.search_off_rounded,
                            title: 'No matching properties',
                            subtitle:
                                'Try clearing filters or searching London, Manchester, Liverpool, or Dubai.',
                            actionLabel: 'Clear filters',
                            onAction: () {
                              setState(() {
                                _cityCtrl.clear();
                                _propertyType = 'All';
                                _minBeds = 0;
                                _maxPrice = null;
                              });
                              _fetch();
                            },
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: _results.length,
                        itemBuilder: (_, i) {
                          final p = _results[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: PropertyCard(
                              property: p,
                              isSaved: widget.appState.savedIds.contains(p.id),
                              onToggleSave: () =>
                                  widget.appState.toggleSaved(p.id),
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
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryTint : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? AppColors.primary : AppColors.navy,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter Properties',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 16),
              const Text('Property Type',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  'All',
                  'Apartment',
                  'Semi-Detached',
                  'Detached',
                  'Terraced',
                  'Commercial',
                ]
                    .map(
                      (t) => ChoiceChip(
                        label: Text(t),
                        selected: _propertyType == t,
                        selectedColor: AppColors.primaryTint,
                        onSelected: (_) => setModal(() => _propertyType = t),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              const Text('Minimum Bedrooms',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [0, 1, 2, 3, 4]
                    .map(
                      (b) => ChoiceChip(
                        label: Text(b == 0 ? 'Any' : '$b+'),
                        selected: _minBeds == b,
                        selectedColor: AppColors.primaryTint,
                        onSelected: (_) => setModal(() => _minBeds = b),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              Text(
                _maxPrice == null
                    ? 'Max Price: No limit'
                    : 'Max Price: £${_maxPrice!.round()}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Slider(
                value: (_maxPrice ?? 1000000).clamp(50000, 1000000),
                min: 50000,
                max: 1000000,
                divisions: 19,
                activeColor: AppColors.primary,
                onChanged: (v) => setModal(() => _maxPrice = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _propertyType = 'All';
                          _minBeds = 0;
                          _maxPrice = null;
                        });
                        Navigator.pop(ctx);
                        _fetch();
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {});
                        Navigator.pop(ctx);
                        _fetch();
                      },
                      child: const Text('Show Results'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
