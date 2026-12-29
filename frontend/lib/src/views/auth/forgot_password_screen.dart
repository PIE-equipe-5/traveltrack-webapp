import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/auth_form_validators.dart';
import 'package:traveltrack/src/viewmodels/auth_viewmodel.dart';
import 'package:traveltrack/src/widgets/auth_back_button.dart';
import 'package:traveltrack/src/widgets/auth_form_field.dart';
import 'package:traveltrack/src/widgets/auth_link_row.dart';
import 'package:traveltrack/src/widgets/auth_screen_header.dart';
import 'package:traveltrack/src/widgets/auth_submit_section.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await authViewModel.sendPasswordResetEmail(_emailController.text.trim());
  }

  void _goToLogin() {
    authViewModel.clearMessages();
    context.go('/auth/login');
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
                AuthBackButton(onPressed: _goToLogin),
                const SizedBox(height: 16),

                AuthScreenHeader(
                  title: AppStrings.forgotPasswordTitle,
                  subtitle: AppStrings.forgotPasswordSubtitle,
                ),
                const SizedBox(height: 32),

                AuthFormField(
                  label: AppStrings.authEmailLabel,
                  hintText: AppStrings.authEmailHint,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) => authViewModel.clearMessages(),
                  validator: AuthFormValidators.validateEmail,
                ),
                const SizedBox(height: 24),

                ListenableBuilder(
                  listenable: authViewModel,
                  builder: (context, _) => AuthSubmitSection(
                    label: AppStrings.forgotPasswordSubmit,
                    onSubmit: _submit,
                    isLoading: authViewModel.isLoading,
                    errorMessage: authViewModel.errorMessage,
                    successMessage: authViewModel.successMessage,
                  ),
                ),
                const SizedBox(height: 20),

                AuthLinkRow(
                  message: AppStrings.forgotPasswordRemembered,
                  linkLabel: AppStrings.authSignIn,
                  onLinkPressed: _goToLogin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
