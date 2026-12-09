import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/widgets/empty_state_card.dart';
import 'guides_screen.dart';
import 'legal_screen.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const EmptyStateCard(
            icon: Icons.support_agent_rounded,
            title: 'MyInvestIn Support',
            subtitle:
                'Need help with a property listing, verification document, or your account? Never send passwords or ID scans over unverified channels.',
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => launchUrl(
              Uri.parse('mailto:support@myinvestin.co.uk'),
            ),
            icon: const Icon(Icons.mail_outline),
            label: const Text('Email support@myinvestin.co.uk'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GuidesScreen()),
            ),
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Read UK Investment Guides'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LegalScreen()),
            ),
            icon: const Icon(Icons.policy_outlined),
            label: const Text('Terms, Privacy & Cookie Policy'),
          ),
        ],
      ),
    );
  }
}
