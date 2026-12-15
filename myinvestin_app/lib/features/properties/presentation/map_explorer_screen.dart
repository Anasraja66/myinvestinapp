import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/network_image_box.dart';
import '../models/property_item.dart';
import 'property_details_screen.dart';

class MapExplorerScreen extends StatefulWidget {
  final AppState appState;
  final List<PropertyItem> properties;
  final String initialIntent;

  const MapExplorerScreen({
    super.key,
    required this.appState,
    required this.properties,
    this.initialIntent = 'sale',
  });

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  final MapController _mapController = MapController();
  int _selectedIdx = 0;
  double _zoom = 11.5;

  LatLng _coordsFor(PropertyItem item) {
    if (item.latitude != null && item.longitude != null) {
      return LatLng(item.latitude!, item.longitude!);
    }
    if (item.city.toLowerCase().contains('dubai')) {
      return const LatLng(25.0888, 55.1462);
    }
    if (item.city.toLowerCase().contains('manchester')) {
      return const LatLng(53.4808, -2.2426);
    }
    return const LatLng(51.5072, -0.1276);
  }

  void _selectPin(int index, List<PropertyItem> items) {
    setState(() => _selectedIdx = index);
    if (index >= 0 && index < items.length) {
      _mapController.move(_coordsFor(items[index]), _zoom);
    }
  }

  void _adjustZoom(double delta, PropertyItem? selected) {
    _zoom = (_zoom + delta).clamp(4.0, 18.0);
    if (selected != null) {
      _mapController.move(_coordsFor(selected), _zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.properties.isNotEmpty
        ? widget.properties
        : widget.appState.allProperties;
    final safeIdx = items.isEmpty ? 0 : _selectedIdx.clamp(0, items.length - 1);
    final selected = items.isNotEmpty ? items[safeIdx] : null;
    final initialCenter = selected != null
        ? _coordsFor(selected)
        : const LatLng(51.5072, -0.1276);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Explorer'),
        actions: [
          if (selected != null)
            TextButton.icon(
              onPressed: () {
                final c = _coordsFor(selected);
                launchUrl(
                  Uri.parse(
                    'https://www.google.com/maps/search/?api=1&query=${c.latitude},${c.longitude}',
                  ),
                  mode: LaunchMode.externalApplication,
                );
              },
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Google Maps'),
            ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: _zoom,
              onPositionChanged: (camera, _) => _zoom = camera.zoom,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'uk.co.myinvestin.myinvestin_app',
              ),
              MarkerLayer(
                markers: [
                  for (var i = 0; i < items.length; i++)
                    Marker(
                      point: _coordsFor(items[i]),
                      width: 96,
                      height: 40,
                      child: _pinMarker(items[i], i, safeIdx, items),
                    ),
                ],
              ),
            ],
          ),
          if (items.isEmpty)
            const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No mapped listings available.'),
                ),
              ),
            ),
          if (selected != null)
            Positioned(
              left: 16,
              right: 16,
              top: 14,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.08),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.location_city,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selected.city,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${items.length} properties plotted (${widget.initialIntent == 'rent' ? 'To Rent' : 'For Sale'})',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (items.length > 1)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.chevron_left),
                            onPressed: () => _selectPin(
                              (safeIdx - 1 + items.length) % items.length,
                              items,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.chevron_right),
                            onPressed: () => _selectPin(
                              (safeIdx + 1) % items.length,
                              items,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          Positioned(
            right: 16,
            bottom: 134,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'map_zoom_in',
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.navy,
                  onPressed: () => _adjustZoom(1.2, selected),
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'map_zoom_out',
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.navy,
                  onPressed: () => _adjustZoom(-1.2, selected),
                  child: const Icon(Icons.remove),
                ),
              ],
            ),
          ),
          if (selected != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PropertyDetailsScreen(
                      appState: widget.appState,
                      property: selected,
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navy.withValues(alpha: 0.14),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: NetworkImageBox(
                          url: selected.images.isNotEmpty
                              ? selected.images.first
                              : '',
                          height: 80,
                          radius: 12,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selected.formattedPrice,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              selected.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                            Text(
                              '${selected.bedrooms} Bed ${selected.type} • ${selected.city}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _pinMarker(
    PropertyItem item,
    int index,
    int safeIdx,
    List<PropertyItem> items,
  ) {
    final active = index == safeIdx;
    final symbol = item.currency.toUpperCase() == 'AED' ? 'AED ' : '£';
    final shortPrice = item.price >= 1000
        ? '$symbol${(item.price / 1000).round()}k'
        : '$symbol${item.price.round()}';

    return GestureDetector(
      onTap: () => _selectPin(index, items),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: active ? AppColors.gold : AppColors.primary,
            width: active ? 2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.16),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.home_rounded,
              size: 14,
              color: active ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                shortPrice,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.white : AppColors.navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
