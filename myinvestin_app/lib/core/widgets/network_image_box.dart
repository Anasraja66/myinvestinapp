import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class NetworkImageBox extends StatelessWidget {
  final String url;
  final double height;
  final double radius;

  const NetworkImageBox({
    super.key,
    required this.url,
    required this.height,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? _fallback()
          : Image.network(
              url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback(),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(
                  height: height,
                  color: AppColors.trackBg,
                  child: const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _fallback() => Container(
        height: height,
        width: double.infinity,
        color: AppColors.primaryTint,
        child: const Center(
          child: Icon(Icons.apartment_rounded, color: AppColors.primary, size: 48),
        ),
      );
}
