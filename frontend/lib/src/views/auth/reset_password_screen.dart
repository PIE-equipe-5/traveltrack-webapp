import 'package:flutter/material.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/auth_form_validators.dart';
import 'package:traveltrack/src/viewmodels/auth_viewmodel.dart';
import 'package:traveltrack/src/widgets/auth_back_button.dart';
import 'package:traveltrack/src/widgets/auth_form_field.dart';
import 'package:traveltrack/src/widgets/auth_screen_header.dart';
import 'package:traveltrack/src/widgets/auth_submit_section.dart';

/// Affiché par le routeur au retour du lien de réinitialisation reçu par email.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  @override
  void initState() {
    super.initState();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Le routeur quitte cet écran dès que le mot de passe est enregistré.
    await authViewModel.updatePassword(_newPasswordController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Abandonne la réinitialisation et ramène à la connexion.
                ListenableBuilder(
                  listenable: authViewModel,
                  builder: (context, _) => AuthBackButton(
                    onPressed: authViewModel.isLoading
                        ? null
                        : authViewModel.cancelPasswordRecovery,
                  ),
                ),
                const SizedBox(height: 16),

                AuthScreenHeader(
                  title: AppStrings.authNewPasswordLabel,
                  subtitle: AppStrings.resetPasswordSubtitle,
                ),
                const SizedBox(height: 32),

                AuthFormField(
                  label: AppStrings.authNewPasswordLabel,
                  hintText: AppStrings.authPasswordHint,
                  controller: _newPasswordController,
                  isPassword: true,
                  onChanged: (_) => authViewModel.clearMessages(),
                  validator: AuthFormValidators.validateNewPassword,
                ),
                const SizedBox(height: 16),

                AuthFormField(
                  label: AppStrings.authConfirmPasswordLabel,
                  hintText: AppStrings.authPasswordHint,
                  controller: _confirmPasswordController,
                  isPassword: true,
                  onChanged: (_) => authViewModel.clearMessages(),
                  validator: (enteredConfirmation) =>
                      AuthFormValidators.validatePasswordConfirmation(
                        enteredConfirmation,
                        _newPasswordController.text,
                      ),
                ),
                const SizedBox(height: 24),

                ListenableBuilder(
                  listenable: authViewModel,
                  builder: (context, _) => AuthSubmitSection(
                    label: AppStrings.resetPasswordSubmit,
                    onSubmit: _submit,
                    isLoading: authViewModel.isLoading,
                    errorMessage: authViewModel.errorMessage,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
