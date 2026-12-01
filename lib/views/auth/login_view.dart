import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/validators.dart';
import '../../repositories/auth_repository.dart';
import '../../viewmodels/login_view_model.dart';
import '../widgets/app_logo.dart';
import '../widgets/password_field.dart';
import '../widgets/submit_button.dart';
import 'register_view.dart';

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => LoginViewModel(context.read<AuthRepository>()),
      child: const _LoginForm(),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    // Bila berhasil, AuthGate otomatis berpindah ke halaman utama.
    context.read<LoginViewModel>().login(
      email: _email.text,
      password: _password.text,
    );
  }

  Future<void> _openRegister() async {
    context.read<LoginViewModel>().clearError();
    final registeredEmail = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const RegisterView()));
    if (registeredEmail == null || !mounted) return;

    _email.text = registeredEmail;
    _password.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Registrasi berhasil. Silakan login.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LoginViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: 16,
                  children: [
                    const Center(child: AppLogo(size: 72)),
                    Text(
                      AppConfig.appName,
                      style: theme.textTheme.headlineMedium,
                      textAlign: .center,
                    ),
                    const Text('Masuk ke akunmu', textAlign: .center),
                    if (viewModel.errorMessage != null &&
                        !viewModel.hasFieldErrors)
                      Text(
                        viewModel.errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: .center,
                      ),
                    TextFormField(
                      key: const Key('login_email'),
                      controller: _email,
                      keyboardType: .emailAddress,
                      textInputAction: .next,
                      autocorrect: false,
                      validator: Validators.email,
                      forceErrorText: viewModel.fieldError('email'),
                      onChanged: (_) => viewModel.clearError(),
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                        errorMaxLines: 3,
                      ),
                    ),
                    PasswordField(
                      key: const Key('login_password'),
                      controller: _password,
                      label: 'Password',
                      validator: Validators.password,
                      errorText: viewModel.fieldError('password'),
                      onChanged: (_) => viewModel.clearError(),
                      textInputAction: .done,
                      onSubmitted: (_) => _submit(),
                    ),
                    SubmitButton(
                      label: 'Masuk',
                      isLoading: viewModel.isLoading,
                      onPressed: _submit,
                    ),
                    TextButton(
                      onPressed: viewModel.isLoading ? null : _openRegister,
                      child: const Text('Belum punya akun? Daftar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
