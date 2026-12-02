import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/submit_button.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/server_form_mixin.dart';

/// Skrin Log Masuk: `POST /api/v1/login` dengan `email` dan `password`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with ServerFormMixin<LoginScreen> {
  static const _email = 'email';
  static const _password = 'password';

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  Map<String, String> get apiFieldMap => const {
    'email': _email,
    'password': _password,
  };

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Sesi berjaya -> AuthGate menukar skrin ke Papan Pemuka.
  void _submit() => submitForm(
    () => AppScope.read(context).login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AuthScaffold(
      header: const _LoginHeader(),
      footer: AuthFooterLink(
        text: AppStrings.noAccount,
        action: AppStrings.registerNow,
        onPressed: submitting
            ? null
            : () => Navigator.of(context).pushNamed(AppRoutes.register),
      ),
      child: Form(
        key: formKey,
        autovalidateMode: autovalidateMode,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.login, style: textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(AppStrings.loginSubtitle, style: textTheme.bodyMedium),
              const SizedBox(height: 24),
              AppTextField(
                label: AppStrings.email,
                hint: AppStrings.emailHint,
                controller: _emailController,
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !submitting,
                validator: validatorFor(_email, Validators.email),
                onChanged: (_) => clearServerError(_email),
              ),
              const SizedBox(height: 16),
              PasswordField(
                label: AppStrings.password,
                hint: AppStrings.passwordHint,
                controller: _passwordController,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !submitting,
                validator: validatorFor(_password, Validators.passwordRequired),
                onChanged: (_) => clearServerError(_password),
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 28),
              SubmitButton(
                label: AppStrings.login,
                loading: submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        const SizedBox(height: 24),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.teal,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg + 4),
          ),
          child: const Icon(
            Icons.verified_user_outlined,
            color: AppColors.white,
            size: 36,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.appName,
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.tagline,
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(
            color: AppColors.white.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
