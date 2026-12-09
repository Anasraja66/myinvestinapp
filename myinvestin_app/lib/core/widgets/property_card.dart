import 'package:flutter/material.dart';
import '../../features/properties/models/property_item.dart';
import '../theme/app_colors.dart';
import 'network_image_box.dart';

class StatPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const StatPill({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.mutedStrong),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.mutedStrong,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PropertyCard extends StatelessWidget {
  final PropertyItem property;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback? onToggleSave;
  final VoidCallback? onQuickAnalysis;

  const PropertyCard({
    super.key,
    required this.property,
    required this.isSaved,
    required this.onTap,
    this.onToggleSave,
    this.onQuickAnalysis,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = property.images.isNotEmpty ? property.images.first : '';
    final matchScore = property.aiMatchScore;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(21)),
                  child: NetworkImageBox(url: imageUrl, height: 185, radius: 0),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color:
                          matchScore != null ? AppColors.primary : AppColors.navy,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (matchScore != null) ...[
                          const Icon(Icons.auto_awesome,
                              color: AppColors.gold, size: 13),
                          const SizedBox(width: 5),
                          Text(
                            'AI Match $matchScore%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ] else
                          Text(
                            property.isRent ? 'For Rent' : 'For Sale',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (onToggleSave != null)
                  Positioned(
                    right: 12,
                    top: 10,
                    child: GestureDetector(
                      onTap: onToggleSave,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white.withValues(alpha: 0.94),
                        child: Icon(
                          isSaved ? Icons.favorite : Icons.favorite_border,
                          color: isSaved ? AppColors.danger : AppColors.primary,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                if (property.images.length > 1)
                  Positioned(
                    right: 12,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.linkInk.withValues(alpha: 0.86),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.photo_camera_outlined,
                              color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            '1 / ${property.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          property.formattedPrice,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.cardInk,
                          ),
                        ),
                      ),
                      if (property.grossYield != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.goldTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${property.grossYield!.toStringAsFixed(1)}% Yield',
                            style: const TextStyle(
                              color: AppColors.goldDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.linkInk,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          property.area.isNotEmpty
                              ? property.area
                              : property.city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      StatPill(
                        icon: Icons.bed_outlined,
                        text: '${property.bedrooms} Beds',
                      ),
                      StatPill(
                        icon: Icons.bathtub_outlined,
                        text: '${property.bathrooms} Baths',
                      ),
                      StatPill(
                        icon: Icons.square_foot,
                        text: property.sizeSqft > 0
                            ? '${property.sizeSqft} sq ft'
                            : property.type,
                      ),
                    ],
                  ),
                  if (property.sourcingTags.isNotEmpty ||
                      onQuickAnalysis != null) ...[
                    const SizedBox(height: 11),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...property.sourcingTags.take(2).map(
                              (tag) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.tagBg,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  tag,
                                  style: const TextStyle(
                                    color: AppColors.chipText,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        if (onQuickAnalysis != null)
                          GestureDetector(
                            onTap: onQuickAnalysis,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Text(
                                'Analysis →',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
