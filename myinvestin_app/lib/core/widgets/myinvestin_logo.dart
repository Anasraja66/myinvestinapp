import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class MyInvestInLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final bool showTagline;

  const MyInvestInLogo({
    super.key,
    this.iconSize = 36,
    this.fontSize = 22,
    this.showTagline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(iconSize * 0.28),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.home_work_rounded,
                    size: iconSize * 0.62,
                    color: AppColors.primary,
                  ),
                  Positioned(
                    right: iconSize * 0.12,
                    top: iconSize * 0.12,
                    child: Icon(
                      Icons.trending_up_rounded,
                      size: iconSize * 0.34,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: AppColors.navy,
                ),
                children: const [
                  TextSpan(text: 'my'),
                  TextSpan(
                    text: 'invest',
                    style: TextStyle(color: AppColors.primary),
                  ),
                  TextSpan(
                    text: 'in',
                    style: TextStyle(color: AppColors.goldDark),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          const Text(
            'Find  •  Invest  •  Grow',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
