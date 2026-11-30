import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/auth_service.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_text_field.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.authService});

  final PasswordResetService? authService;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  late final PasswordResetService _authService =
      widget.authService ?? AuthService();

  bool _isSending = false;
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (_isSending || !_formKey.currentState!.validate()) return;

    setState(() {
      _isSending = true;
      _sentTo = null;
    });

    final email = _emailController.text.trim();
    final error = await _authService.resetPassword(email: email);
    if (!mounted) return;

    setState(() {
      _isSending = false;
      if (error == null) _sentTo = email;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Password reset link sent to $email.'),
        backgroundColor: error == null ? AppColors.primary : AppColors.danger,
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your university email.';
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(email)) return 'Enter a valid email address.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Reset password',
      subtitle: 'We will send a recovery link to your university email',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              fieldKey: const Key('reset_email_field'),
              label: 'University email',
              hint: 'student@university.edu',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              controller: _emailController,
              validator: _validateEmail,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              key: const Key('reset_password_button'),
              onPressed: _isSending ? null : _sendResetLink,
              child: _isSending
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Send reset link'),
            ),
            if (_sentTo != null) ...[
              const SizedBox(height: 12),
              Text(
                'Reset link sent to $_sentTo',
                key: const Key('reset_success_message'),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.primary),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to login'),
            ),
          ],
        ),
      ),
    );
  }
}
