import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/myinvestin_logo.dart';
import '../../../core/widgets/social_brand_icons.dart';
import '../../shell/presentation/main_shell.dart';

class AuthScreen extends StatefulWidget {
  final AppState appState;

  const AuthScreen({super.key, required this.appState});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignUp = false;
  bool _usePhone = false;
  bool _obscure = true;
  bool _loading = false;
  String _selectedRole = 'buyer';
  String _dialCode = '+44';

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.length < 6) {
      _showMsg('Enter a valid email and password (at least 6 characters).');
      return;
    }
    if (_isSignUp && _nameCtrl.text.trim().isEmpty) {
      _showMsg('Please enter your full name.');
      return;
    }

    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        await widget.appState.register(
          email: email,
          password: pass,
          name: _nameCtrl.text.trim(),
          phone: '$_dialCode ${_phoneCtrl.text.trim()}'.trim(),
          role: _selectedRole,
        );
      } else {
        await widget.appState.login(email, pass);
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => MainShell(appState: widget.appState)),
        (_) => false,
      );
    } catch (e) {
      _showMsg(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(String email, String password) {
    setState(() {
      _isSignUp = false;
      _usePhone = false;
      _emailCtrl.text = email;
      _passCtrl.text = password;
    });
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showForgotPasswordDialog() async {
    final emailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final codeCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    var codeRequested = false;
    var busy = false;
    String? statusMsg;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Reset Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Account Email',
                    hintText: 'name@example.com',
                  ),
                ),
                if (codeRequested) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: codeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '6-digit Reset Code',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: newPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New Password (min 6 chars)',
                    ),
                  ),
                ],
                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    statusMsg!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.mutedStrong,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Close'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(120, 42)),
              onPressed: busy
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      if (email.isEmpty) {
                        setDialogState(
                            () => statusMsg = 'Please enter your email.');
                        return;
                      }
                      setDialogState(() {
                        busy = true;
                        statusMsg = null;
                      });
                      try {
                        if (!codeRequested) {
                          final res =
                              await widget.appState.api.forgotPassword(email);
                          if (!dialogCtx.mounted) return;
                          setDialogState(() {
                            busy = false;
                            codeRequested = true;
                            statusMsg = res.message;
                          });
                        } else {
                          if (codeCtrl.text.trim().length < 4 ||
                              newPassCtrl.text.length < 6) {
                            setDialogState(() {
                              busy = false;
                              statusMsg =
                                  'Enter the reset code and a 6+ char password.';
                            });
                            return;
                          }
                          await widget.appState.api.resetPassword(
                            email: email,
                            code: codeCtrl.text.trim(),
                            newPassword: newPassCtrl.text,
                          );
                          if (!dialogCtx.mounted) return;
                          Navigator.pop(dialogCtx);
                          if (!mounted) return;
                          _emailCtrl.text = email;
                          _showMsg('Password reset! You can now log in.');
                        }
                      } catch (e) {
                        if (dialogCtx.mounted) {
                          setDialogState(() {
                            busy = false;
                            statusMsg = e.toString();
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
                  : Text(codeRequested ? 'Reset Password' : 'Send Code'),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 300), () {
      emailCtrl.dispose();
      codeCtrl.dispose();
      newPassCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 56),
                      const MyInvestInLogo(iconSize: 38, fontSize: 23),
                      TextButton(
                        onPressed: () => Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                MainShell(appState: widget.appState),
                          ),
                          (_) => false,
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Website-matched clean white Auth Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.navy.withValues(alpha: 0.05),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isSignUp
                              ? 'Create your MyInvestin account'
                              : 'Sign in to MyInvestin',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.trackBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _segmentBtn(
                                  'Log in',
                                  !_isSignUp,
                                  () => setState(() => _isSignUp = false),
                                ),
                              ),
                              Expanded(
                                child: _segmentBtn(
                                  'Create account',
                                  _isSignUp,
                                  () => setState(() => _isSignUp = true),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: 18),
                          const Text(
                            'SELECT YOUR ACCOUNT TYPE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: AppColors.mutedStrong,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                _roleTile('buyer', 'Buyer / Investor'),
                                _roleTile('owner', 'Owner / Seller'),
                                _roleTile('agent', 'Estate Agent'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Identity and property evidence are submitted securely when you list a property.',
                            style:
                                TextStyle(color: AppColors.muted, fontSize: 12),
                          ),
                          const SizedBox(height: 14),
                          _fieldLabel('FULL NAME'),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Anas Raja',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _methodPill('Email', !_usePhone,
                                () => setState(() => _usePhone = false)),
                            const SizedBox(width: 8),
                            _methodPill('Phone OTP', _usePhone,
                                () => setState(() => _usePhone = true)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_usePhone) ...[
                          _fieldLabel('PHONE NUMBER'),
                          Row(
                            children: [
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _dialCode,
                                    items: const ['+44', '+1', '+971', '+92']
                                        .map((c) => DropdownMenuItem(
                                            value: c, child: Text(c)))
                                        .toList(),
                                    onChanged: (v) => setState(
                                        () => _dialCode = v ?? '+44'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    hintText: '7700 900123',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],
                        _fieldLabel('EMAIL ADDRESS'),
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'name@example.com',
                          ),
                        ),
                        const SizedBox(height: 14),
                        _fieldLabel('PASSWORD'),
                        TextField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            hintText: 'At least 6 characters',
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.muted,
                              ),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                        ),
                        if (!_isSignUp)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _showForgotPasswordDialog,
                              child: const Text(
                                'Forgot password?',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 18),
                        ElevatedButton(
                          onPressed: _loading ? null : _submit,
                          child: _loading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.2,
                                  ),
                                )
                              : Text(
                                  _isSignUp ? 'Create account' : 'Log in',
                                ),
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Expanded(child: Divider(color: AppColors.border)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'or continue with',
                                style: TextStyle(
                                    color: AppColors.muted, fontSize: 12),
                              ),
                            ),
                            Expanded(child: Divider(color: AppColors.border)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _socialBtn(
                                const GoogleLogoIcon(size: 22), 'Google'),
                            _socialBtn(
                              const Icon(Icons.apple,
                                  color: Colors.black, size: 26),
                              'Apple',
                            ),
                            _socialBtn(
                                const MicrosoftLogoIcon(size: 20), 'Microsoft'),
                          ],
                        ),
                        if (kDebugMode) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Quick Demo Accounts:',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 6,
                            children: [
                              _demoChip('Buyer', 'investor@myinvestin.co.uk',
                                  'Invest2026!'),
                              _demoChip('Agent', 'agent@myinvestin.co.uk',
                                  'Invest2026!'),
                              _demoChip('Admin', 'admin@myinvestin.co.uk',
                                  'Admin2026!'),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: AppColors.mutedStrong,
          ),
        ),
      );

  Widget _methodPill(String label, bool active, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active ? AppColors.primaryTint : AppColors.bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? AppColors.primary : AppColors.mutedStrong,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      );

  Widget _demoChip(String label, String email, String pass) => ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 11.5)),
        backgroundColor: AppColors.bg,
        onPressed: () => _fillDemo(email, pass),
      );

  Widget _segmentBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : AppColors.tabMuted,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }

  Widget _roleTile(String value, String label) {
    final active = _selectedRole == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = value),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : AppColors.navy,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }

  Widget _socialBtn(Widget iconWidget, String provider) {
    return GestureDetector(
      onTap: () => _showMsg(
          '$provider OAuth connects via Firebase Auth when production keys are added.'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 7),
        width: 56,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Center(child: iconWidget),
      ),
    );
  }
}
