import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/primary_button.dart';
import 'reset_password_page.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _auth = AuthService();
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await _auth.forgotPassword(_email.text.trim());
      if (!mounted) return;
      setState(() => _sent = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openReset() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ResetPasswordPage(email: _email.text.trim()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            const AuthHeader(
              title: 'Forgot password?',
              subtitle:
              "Enter your email and we'll send you a 6-digit code to reset it.",
              showBack: true,
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _sent ? _buildSent() : _buildForm(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        children: [
          AuthTextField(
            controller: _email,
            label: 'Email',
            hint: 'you@example.com',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.email,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
              label: 'Send code', loading: _loading, onPressed: _submit),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Back to log in',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Widget _buildSent() {
    return Column(
      key: const ValueKey('sent'),
      children: [
        const SizedBox(height: 12),
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary.withValues(alpha: 0.12),
          ),
          child: const Icon(Icons.mark_email_read_outlined,
              size: 40, color: AppColors.primary),
        ),
        const SizedBox(height: 20),
        const Text('Check your inbox',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        Text(
          'If ${_email.text.trim()} has an account, we sent a 6-digit code to it. The code works for 15 minutes.',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 14, height: 1.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 28),
        PrimaryButton(label: 'Enter code', onPressed: _openReset),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.maybePop(context),
          child: const Text('Back to log in',
              style: TextStyle(
                  fontWeight: FontWeight.w600, color: AppColors.primary)),
        ),
      ],
    );
  }
}
