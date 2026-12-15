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
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final res = await widget.appState.api.fetchMyListings();
      if (mounted) setState(() => _items = res);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _editListing(PropertyItem item) async {
    final titleCtrl = TextEditingController(text: item.title);
    final priceCtrl =
        TextEditingController(text: item.price.toStringAsFixed(0));
    var available = item.isAvailable;
    var busy = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Edit Listing'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Price (${item.currency})',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available for Enquiries'),
                  value: available,
                  onChanged: (v) => setDialogState(() => available = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
              onPressed: busy
                  ? null
                  : () async {
                      final newPrice = double.tryParse(priceCtrl.text.trim());
                      if (titleCtrl.text.trim().isEmpty ||
                          newPrice == null ||
                          newPrice <= 0) {
                        return;
                      }
                      setDialogState(() => busy = true);
                      try {
                        await widget.appState.api.updateProperty(item.id, {
                          'title': titleCtrl.text.trim(),
                          'price': newPrice,
                          'is_available': available,
                        });
                        if (!dialogCtx.mounted) return;
                        Navigator.pop(dialogCtx);
                        await Future.wait([
                          _load(),
                          widget.appState.refreshProperties(),
                        ]);
                      } catch (e) {
                        if (dialogCtx.mounted) {
                          setDialogState(() => busy = false);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString())),
                          );
                        }
                      }
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), () {
      titleCtrl.dispose();
      priceCtrl.dispose();
    });
  }

  Future<void> _deleteListing(PropertyItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Listing?'),
        content: Text(
          'Permanently remove "${item.title}"? Buyers will no longer see it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(90, 40),
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.appState.api.deleteProperty(item.id);
      await Future.wait([_load(), widget.appState.refreshProperties()]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Listings')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ListPropertyScreen(appState: widget.appState),
            ),
          );
          _load();
        },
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
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                        itemCount: _items.length,
                        itemBuilder: (_, i) {
                          final p = _items[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                PropertyCard(
                                  property: p,
                                  isSaved:
                                      widget.appState.savedIds.contains(p.id),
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
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: p.isApproved
                                            ? AppColors.primaryTint
                                            : AppColors.goldSoftBg,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(
                                        p.isApproved
                                            ? (p.isAvailable
                                                ? 'Live'
                                                : 'Marked Unavailable')
                                            : 'Pending Admin Review',
                                        style: TextStyle(
                                          color: p.isApproved
                                              ? AppColors.primary
                                              : AppColors.goldDark,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton.icon(
                                      onPressed: () => _editListing(p),
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 16),
                                      label: const Text('Edit'),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.danger,
                                      ),
                                      onPressed: () => _deleteListing(p),
                                      icon: const Icon(Icons.delete_outline,
                                          size: 16),
                                      label: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
