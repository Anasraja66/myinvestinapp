import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/auth_screen.dart';

class EditProfileScreen extends StatefulWidget {
  final AppState appState;

  const EditProfileScreen({super.key, required this.appState});

  /// Reusable account deletion confirmation dialog for store compliance.
  static Future<void> showDeleteAccountDialog(
    BuildContext context,
    AppState appState,
  ) async {
    final passCtrl = TextEditingController();
    var busy = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Delete Account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This will permanently delete your MyInvestIn account, saved properties, and listings. This action cannot be undone.',
                style: TextStyle(fontSize: 13, color: AppColors.mutedStrong),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirm with your password',
                  errorText: errorMsg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                minimumSize: const Size(110, 42),
              ),
              onPressed: busy
                  ? null
                  : () async {
                      final pwd = passCtrl.text;
                      if (pwd.isEmpty) {
                        setDialogState(
                            () => errorMsg = 'Enter your current password');
                        return;
                      }
                      setDialogState(() {
                        busy = true;
                        errorMsg = null;
                      });
                      try {
                        await appState.deleteAccount(pwd);
                        if (!dialogCtx.mounted) return;
                        Navigator.pop(dialogCtx);
                        if (!context.mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AuthScreen(appState: appState),
                          ),
                          (_) => false,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Your account has been deleted.')),
                        );
                      } catch (e) {
                        if (dialogCtx.mounted) {
                          setDialogState(() {
                            busy = false;
                            errorMsg = e.toString();
                          });
                        }
                      }
                    },
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Delete Forever'),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), passCtrl.dispose);
  }

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _agencyCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _licenseCtrl;
  late final TextEditingController _bioCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = widget.appState.currentUser;
    _nameCtrl = TextEditingController(text: u?.name ?? '');
    _phoneCtrl = TextEditingController(text: u?.phone ?? '');
    _companyCtrl = TextEditingController(text: u?.companyName ?? '');
    _agencyCtrl = TextEditingController(text: u?.agencyName ?? '');
    _websiteCtrl = TextEditingController(text: u?.agencyWebsite ?? '');
    _licenseCtrl = TextEditingController(text: u?.agentLicenseNo ?? '');
    _bioCtrl = TextEditingController(text: u?.agentBio ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _companyCtrl.dispose();
    _agencyCtrl.dispose();
    _websiteCtrl.dispose();
    _licenseCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Full name is required.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.appState.updateProfile({
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'company_name': _companyCtrl.text.trim(),
        'agency_name': _agencyCtrl.text.trim(),
        'agency_website': _websiteCtrl.text.trim(),
        'agent_license_no': _licenseCtrl.text.trim(),
        'agent_bio': _bioCtrl.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var busy = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Change Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password (min 6 chars)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    errorText: errorMsg,
                  ),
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
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
              onPressed: busy
                  ? null
                  : () async {
                      if (currentCtrl.text.isEmpty ||
                          newCtrl.text.length < 6) {
                        setDialogState(() => errorMsg =
                            'New password must be at least 6 characters.');
                        return;
                      }
                      if (newCtrl.text != confirmCtrl.text) {
                        setDialogState(
                            () => errorMsg = 'Passwords do not match.');
                        return;
                      }
                      setDialogState(() {
                        busy = true;
                        errorMsg = null;
                      });
                      try {
                        await widget.appState.changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );
                        if (!dialogCtx.mounted) return;
                        Navigator.pop(dialogCtx);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Password updated successfully!')),
                        );
                      } catch (e) {
                        if (dialogCtx.mounted) {
                          setDialogState(() {
                            busy = false;
                            errorMsg = e.toString();
                          });
                        }
                      }
                    },
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Update'),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), () {
      currentCtrl.dispose();
      newCtrl.dispose();
      confirmCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.appState.currentUser?.role ?? 'buyer';
    final isPartner = role == 'agent' || role == 'owner' || role == 'admin';

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Full Name *',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _companyCtrl,
            decoration: const InputDecoration(
              labelText: 'Company Name (optional)',
              prefixIcon: Icon(Icons.business_outlined),
            ),
          ),
          if (isPartner) ...[
            const SizedBox(height: 20),
            const Text(
              'Agency & Partner Branding',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _agencyCtrl,
              decoration: const InputDecoration(labelText: 'Agency Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _websiteCtrl,
              decoration: const InputDecoration(labelText: 'Agency Website'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _licenseCtrl,
              decoration: const InputDecoration(labelText: 'License / ARLA No'),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _bioCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Investor / Agent Bio'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Save Changes'),
          ),
          const SizedBox(height: 24),
          const Divider(color: AppColors.border),
          const SizedBox(height: 14),
          const Text(
            'Account Security',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _showChangePasswordDialog,
            icon: const Icon(Icons.lock_reset_outlined),
            label: const Text('Change Password'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            onPressed: () => EditProfileScreen.showDeleteAccountDialog(
              context,
              widget.appState,
            ),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Delete Account Permanently'),
          ),
        ],
      ),
    );
  }
}
