import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/validators.dart';
import '../../repositories/auth_repository.dart';
import '../../viewmodels/register_view_model.dart';
import '../widgets/password_field.dart';
import '../widgets/submit_button.dart';

/// Ditutup dengan membawa email yang terdaftar bila registrasi berhasil.
class RegisterView extends StatelessWidget {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => RegisterViewModel(context.read<AuthRepository>()),
      child: const _RegisterForm(),
    );
  }
}

class _RegisterForm extends StatefulWidget {
  const _RegisterForm();

  @override
  State<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<_RegisterForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final email = _email.text.trim();
    final success = await context.read<RegisterViewModel>().register(
      name: _name.text,
      email: email,
      phone: _phone.text,
      password: _password.text,
      passwordConfirmation: _confirmation.text,
    );
    if (success && mounted) Navigator.of(context).pop(email);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RegisterViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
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
                    if (viewModel.errorMessage != null &&
                        !viewModel.hasFieldErrors)
                      Text(
                        viewModel.errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: .center,
                      ),
                    _textField(
                      viewModel,
                      field: 'name',
                      label: 'Nama lengkap',
                      controller: _name,
                      capitalization: .words,
                      validator: (value) => Validators.required(value, 'Nama'),
                    ),
                    _textField(
                      viewModel,
                      field: 'email',
                      label: 'Email',
                      controller: _email,
                      keyboardType: .emailAddress,
                      validator: Validators.email,
                    ),
                    _textField(
                      viewModel,
                      field: 'phone',
                      label: 'Nomor telepon (opsional)',
                      controller: _phone,
                      keyboardType: .phone,
                    ),
                    PasswordField(
                      key: const Key('register_password'),
                      controller: _password,
                      label: 'Password',
                      validator: Validators.password,
                      errorText: viewModel.fieldError('password'),
                      onChanged: (_) => viewModel.clearError(),
                      textInputAction: .next,
                    ),
                    PasswordField(
                      key: const Key('register_password_confirmation'),
                      controller: _confirmation,
                      label: 'Ulangi password',
                      validator: (value) => Validators.passwordConfirmation(
                        value,
                        _password.text,
                      ),
                      onChanged: (_) => viewModel.clearError(),
                      textInputAction: .done,
                      onSubmitted: (_) => _submit(),
                    ),
                    SubmitButton(
                      label: 'Daftar',
                      isLoading: viewModel.isLoading,
                      onPressed: _submit,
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

  Widget _textField(
    RegisterViewModel viewModel, {
    required String field,
    required String label,
    required TextEditingController controller,
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
    TextCapitalization capitalization = .none,
  }) {
    return TextFormField(
      key: Key('register_$field'),
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: capitalization,
      textInputAction: .next,
      autocorrect: false,
      validator: validator,
      forceErrorText: viewModel.fieldError(field),
      onChanged: (_) => viewModel.clearError(),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        errorMaxLines: 3,
      ),
    );
  }
}
