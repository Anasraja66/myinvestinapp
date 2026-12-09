import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/property_card.dart';
import '../../auth/presentation/auth_screen.dart';
import '../models/property_item.dart';
import 'list_property_screen.dart';
import 'property_details_screen.dart';

class MyListingsScreen extends StatefulWidget {
  final AppState appState;

  const MyListingsScreen({super.key, required this.appState});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  bool _loading = true;
  List<PropertyItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.appState.isAuthenticated) {
      setState(() => _loading = false);
      return;
    }
    try {
      final res = await widget.appState.api.fetchMyListings();
      if (mounted) setState(() => _items = res);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Listings')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ListPropertyScreen(appState: widget.appState),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('List Property'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : !widget.appState.isAuthenticated
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.lock_outline,
                    title: 'Sign in to manage your listings',
                    subtitle:
                        'View approval status, edit prices, and upload documents.',
                    actionLabel: 'Sign In',
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AuthScreen(appState: widget.appState),
                      ),
                    ),
                  ),
                )
              : _items.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: EmptyStateCard(
                        icon: Icons.home_work_outlined,
                        title: 'No properties listed yet',
                        subtitle:
                            'Tap "List Property" below to publish your first property.',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      itemBuilder: (_, i) {
                        final p = _items[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: PropertyCard(
                            property: p,
                            isSaved: widget.appState.savedIds.contains(p.id),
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
    );
  }
}
