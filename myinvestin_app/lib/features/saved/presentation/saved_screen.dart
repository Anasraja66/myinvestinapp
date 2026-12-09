import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/property_card.dart';
import '../../properties/presentation/property_details_screen.dart';
import '../../properties/presentation/property_search_screen.dart';

class SavedScreen extends StatefulWidget {
  final AppState appState;

  const SavedScreen({super.key, required this.appState});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final savedProps = widget.appState.allProperties
        .where((p) => widget.appState.savedIds.contains(p.id))
        .toList();
    final alerts = widget.appState.notifications
        .where((n) => n.category == 'alert')
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Saved Properties',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.trackBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _tabBtn(
                    'Properties (${savedProps.length})',
                    _tab == 0,
                    () => setState(() => _tab = 0),
                  ),
                ),
                Expanded(
                  child: _tabBtn(
                    'Alerts (${alerts.length})',
                    _tab == 1,
                    () => setState(() => _tab = 1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_tab == 0) ...[
            if (savedProps.isEmpty)
              EmptyStateCard(
                icon: Icons.favorite_border,
                title: 'No saved properties yet',
                subtitle: 'Tap the heart icon on any listing to save it here.',
                actionLabel: 'Browse Properties',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        PropertySearchScreen(appState: widget.appState),
                  ),
                ),
              )
            else
              ...savedProps.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    children: [
                      PropertyCard(
                        property: p,
                        isSaved: true,
                        onToggleSave: () => widget.appState.toggleSaved(p.id),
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
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PropertyDetailsScreen(
                                    appState: widget.appState,
                                    property: p,
                                  ),
                                ),
                              ),
                              child: const Text('View Details'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          TextButton.icon(
                            onPressed: () => widget.appState.toggleSaved(p.id),
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.danger),
                            label: const Text(
                              'Remove',
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ] else ...[
            if (alerts.isEmpty)
              const EmptyStateCard(
                icon: Icons.notifications_active_outlined,
                title: 'No active price alerts',
                subtitle: 'Price drop and new match alerts will appear here.',
              )
            else
              ...alerts.map(
                (a) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.primaryTint,
                      child:
                          Icon(Icons.trending_down, color: AppColors.primary),
                    ),
                    title: Text(a.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(a.subtitle),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _tabBtn(String text, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : AppColors.tabMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
