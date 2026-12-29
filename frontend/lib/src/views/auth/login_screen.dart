import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/auth_form_validators.dart';
import 'package:traveltrack/src/viewmodels/auth_viewmodel.dart';
import 'package:traveltrack/src/widgets/auth_form_field.dart';
import 'package:traveltrack/src/widgets/auth_link_row.dart';
import 'package:traveltrack/src/widgets/auth_screen_header.dart';
import 'package:traveltrack/src/widgets/auth_submit_section.dart';
import 'package:traveltrack/src/widgets/message_dialog.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _emailController;
  late TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Pas de navigation manuelle ici : GoRouter réagit automatiquement au
    // changement de session via `refreshListenable` + `redirect` (voir
    // app_router.dart) et nous enverra sur /map dès que la connexion réussit.
    final isSignedIn = await authViewModel.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    final signInErrorMessage = authViewModel.errorMessage;
    if (isSignedIn || signInErrorMessage == null || !mounted) return;
    // La popup remplace le message d'erreur affiché sous le bouton.
    authViewModel.clearMessages();
    await showMessageDialog(
      context: context,
      title: AppStrings.signInFailedTitle,
      message: signInErrorMessage,
    );
  }

  void _navigateTo(String location) {
    authViewModel.clearMessages();
    context.go(location);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthScreenHeader(
                  title: AppStrings.loginTitle,
                  subtitle: AppStrings.loginSubtitle,
                ),
                const SizedBox(height: 40),

                AuthFormField(
                  label: AppStrings.authEmailLabel,
                  hintText: AppStrings.authEmailHint,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) => authViewModel.clearMessages(),
                  validator: AuthFormValidators.validateEmail,
                ),
                const SizedBox(height: 20),

                AuthFormField(
                  label: AppStrings.authPasswordLabel,
                  hintText: AppStrings.authPasswordHint,
                  controller: _passwordController,
                  isPassword: true,
                  onChanged: (_) => authViewModel.clearMessages(),
                  validator: AuthFormValidators.validateExistingPassword,
                ),
                const SizedBox(height: 12),

                // Forgot Password Link
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _navigateTo('/auth/forgot-password'),
                    child: Text(AppStrings.loginForgotPasswordLink),
                  ),
                ),
                const SizedBox(height: 24),

                ListenableBuilder(
                  listenable: authViewModel,
                  builder: (context, _) {
                    final isLoading = authViewModel.isLoading;
                    return Column(
                      children: [
                        AuthSubmitSection(
                          label: AppStrings.authSignIn,
                          onSubmit: _submit,
                          isLoading: isLoading,
                          errorMessage: authViewModel.errorMessage,
                        ),
                        const SizedBox(height: 20),

                        // Divider
                        Row(
                          children: [
                            Expanded(
                              child: Divider(color: colorScheme.outlineVariant),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                AppStrings.authOr,
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: colorScheme.outlineVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Social Login Buttons
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isLoading
                                ? null
                                : authViewModel.signInWithGoogle,
                            icon: const Text('G'),
                            label: Text(AppStrings.authContinueWithGoogle),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 32),

                AuthLinkRow(
                  message: AppStrings.loginNoAccount,
                  linkLabel: AppStrings.authCreateAccount,
                  onLinkPressed: () => _navigateTo('/auth/register'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
