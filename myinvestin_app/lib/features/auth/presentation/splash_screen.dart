import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/myinvestin_logo.dart';
import '../../../core/widgets/network_image_box.dart';
import '../../shell/presentation/main_shell.dart';
import 'auth_screen.dart';

class SplashScreen extends StatefulWidget {
  final AppState appState;

  const SplashScreen({super.key, required this.appState});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  final _slides = const [
    (
      title: 'Premium Properties\nin the UK & Dubai',
      subtitle: 'Curated BMV deals, residential homes & high-yield rentals.',
      image:
          'https://images.unsplash.com/photo-1513635269975-59663e0ac1ad?w=1000',
    ),
    (
      title: 'AI Property Finder\n& Instant Valuations',
      subtitle: 'Analyse any UK postcode with HM Land Registry comparables.',
      image:
          'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=1000',
    ),
    (
      title: 'Direct Owner & Agent\nVerified Listings',
      subtitle: 'Calculate mortgage, SDLT/LTT/LBTT & request viewings in seconds.',
      image:
          'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=1000',
    ),
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _openAuth() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => AuthScreen(appState: widget.appState)),
    );
  }

  void _browseGuest() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => MainShell(appState: widget.appState)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primaryTint,
              AppColors.bg,
              Color(0xFFE1F2F4),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: Column(
              children: [
                const SizedBox(height: 14),
                const MyInvestInLogo(
                    iconSize: 46, fontSize: 28, showTagline: true),
                const SizedBox(height: 22),
                Expanded(
                  child: PageView.builder(
                    controller: _pageCtrl,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) {
                      final s = _slides[i];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            NetworkImageBox(
                                url: s.image, height: 340, radius: 24),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    AppColors.navy.withValues(alpha: 0.72),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 18,
                              right: 18,
                              bottom: 20,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    s.subtitle,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _page == i ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _page == i
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _openAuth,
                  child: const Text('Get Started  →'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _browseGuest,
                  child: const Text(
                    'Browse properties without signing in',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
