import 'package:flutter/material.dart';

/// Exact brand & UI color tokens extracted from https://myinvestin.co.uk.
class AppColors {
  AppColors._();

  // Brand Teal (--mi-primary & states)
  static const Color primary = Color(0xFF08788A);
  static const Color primaryHover = Color(0xFF066475);
  static const Color primaryPressed = Color(0xFF054E5D);
  static const Color primaryTint = Color(0xFFEAF5F6);
  static const Color primaryTintPressed = Color(0xFFDAEBED);
  static const Color brightTeal = Color(0xFF00B4D8);

  // Gold / Amber Accent (--mi-gold)
  static const Color gold = Color(0xFFCBA135);
  static const Color goldDark = Color(0xFFA8872B);
  static const Color goldTint = Color(0x1ACBA135);
  static const Color goldSoftBg = Color(0xFFFFF5DE);

  // Dark Navy & Text Ink (--mi-navy, --text-primary)
  static const Color navy = Color(0xFF0F172A);
  static const Color cardInk = Color(0xFF15253B);
  static const Color linkInk = Color(0xFF17384C);
  static const Color muted = Color(0xFF64748B);
  static const Color mutedStrong = Color(0xFF475569);
  static const Color tabMuted = Color(0xFF5C6B7C);
  static const Color chipText = Color(0xFF315D67);

  // Surfaces & Borders (--mi-bg, --mi-card, --mi-border)
  static const Color bg = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color trackBg = Color(0xFFEEF3F5);
  static const Color tagBg = Color(0xFFEDF5F6);
  static const Color termsStrip = Color(0xFFF3F8F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color cardBorder = Color(0xFFDFE6EA);
  static const Color inputBorder = Color(0xFFCBD5E1);

  // Semantic Status
  static const Color success = Color(0xFF146C43);
  static const Color successBg = Color(0xFFE8F5EE);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerBg = Color(0xFFFEE4E2);
}
