import 'package:flutter/material.dart';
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
  int _selectedIdx = 0;

  @override
  Widget build(BuildContext context) {
    final items = widget.properties.isNotEmpty
        ? widget.properties
        : widget.appState.allProperties;
    final selected = items.isNotEmpty
        ? items[_selectedIdx.clamp(0, items.length - 1)]
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Explorer'),
        actions: [
          if (selected != null &&
              selected.latitude != null &&
              selected.longitude != null)
            TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(
                  'https://www.google.com/maps/search/?api=1&query=${selected.latitude},${selected.longitude}',
                ),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Google Maps'),
            ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE7F2F4),
                  Color(0xFFF3F8F9),
                  Color(0xFFE3EEF0),
                ],
              ),
            ),
            child: CustomPaint(
              painter: _MapGridPainter(),
              child: SizedBox.expand(
                child: items.isEmpty
                    ? const Center(child: Text('No mapped listings available.'))
                    : LayoutBuilder(
                        builder: (context, constraints) => Stack(
                          children: [
                            for (var i = 0; i < items.length; i++)
                              _pinMarker(
                                items[i],
                                i,
                                constraints.maxWidth,
                                constraints.maxHeight,
                              ),
                          ],
                        ),
                      ),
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
                  ],
                ),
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

  Widget _pinMarker(PropertyItem item, int index, double w, double h) {
    final active = index == _selectedIdx;
    final leftFactor = 0.14 + ((index * 0.21) % 0.68);
    final topFactor = 0.22 + ((index * 0.17) % 0.45);
    final shortPrice = item.price >= 1000
        ? '£${(item.price / 1000).round()}k'
        : '£${item.price.round()}';

    return Positioned(
      left: w * leftFactor,
      top: h * topFactor,
      child: GestureDetector(
        onTap: () => setState(() => _selectedIdx = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
            children: [
              Icon(
                Icons.home_rounded,
                size: 14,
                color: active ? Colors.white : AppColors.primary,
              ),
              const SizedBox(width: 4),
              Text(
                shortPrice,
                style: TextStyle(
                  color: active ? Colors.white : AppColors.navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 3;
    final minorPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.08)
      ..strokeWidth = 1;

    for (double x = 0; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), minorPaint);
    }
    for (double y = 0; y < size.height; y += 48) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), minorPaint);
    }
    canvas.drawLine(
      Offset(0, size.height * 0.35),
      Offset(size.width, size.height * 0.55),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.32, 0),
      Offset(size.width * 0.65, size.height),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
