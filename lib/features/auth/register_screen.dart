import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/submit_button.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/server_form_mixin.dart';

/// Skrin Daftar Akaun: `POST /api/v1/register` dengan
/// `name`, `email`, `password`, `password_confirmation`.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with ServerFormMixin<RegisterScreen> {
  static const _name = 'name';
  static const _email = 'email';
  static const _password = 'password';
  static const _confirm = 'password_confirmation';

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  // Disahkan: ralat "pengesahan tidak sepadan" dipulangkan pada kunci
  // `password`, jadi ia dipaparkan di bawah medan Kata Laluan.
  @override
  Map<String, String> get apiFieldMap => const {
    'name': _name,
    'email': _email,
    'password': _password,
    'password_confirmation': _confirm,
  };

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _goToLogin() => Navigator.of(context).maybePop();

  void _submit() => submitForm(() async {
    final session = AppScope.read(context);
    final startedSession = await session.register(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      passwordConfirmation: _confirmController.text,
    );
    // Jika sesi dimulakan, AuthGate menutup skrin ini dan membuka
    // Papan Pemuka. Jika respons tiada token, kembali ke Log Masuk.
    if (!startedSession && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.registerSuccessPleaseLogin)),
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !submitting,
      child: AuthScaffold(
        header: _RegisterHeader(onBack: submitting ? null : _goToLogin),
        footer: AuthFooterLink(
          text: AppStrings.haveAccount,
          action: AppStrings.login,
          onPressed: submitting ? null : _goToLogin,
        ),
        child: Form(
          key: formKey,
          autovalidateMode: autovalidateMode,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: AppStrings.fullName,
                  hint: AppStrings.fullNameHint,
                  controller: _nameController,
                  prefixIcon: Icons.person_outline,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  enabled: !submitting,
                  validator: validatorFor(_name, Validators.name),
                  onChanged: (_) => clearServerError(_name),
                ),
                const SizedBox(height: 16),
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
                  hint: AppStrings.newPasswordHint,
                  controller: _passwordController,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !submitting,
                  validator: validatorFor(_password, Validators.newPassword),
                  onChanged: (_) => clearServerError(_password),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  label: AppStrings.confirmPassword,
                  hint: AppStrings.confirmPasswordHint,
                  controller: _confirmController,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !submitting,
                  validator: validatorFor(
                    _confirm,
                    (value) => Validators.confirmPassword(
                      value,
                      _passwordController.text,
                    ),
                  ),
                  onChanged: (_) => clearServerError(_confirm),
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 28),
                SubmitButton(
                  label: AppStrings.register,
                  loading: submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisterHeader extends StatelessWidget {
  const _RegisterHeader({required this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthBackButton(onPressed: onBack),
        const SizedBox(height: 20),
        Text(
          AppStrings.register,
          style: textTheme.headlineSmall?.copyWith(color: AppColors.white),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.registerSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.white.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
