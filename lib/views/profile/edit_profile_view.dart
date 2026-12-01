import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/profile.dart';
import '../../repositories/profile_repository.dart';
import '../../viewmodels/edit_profile_view_model.dart';
import '../widgets/submit_button.dart';

/// Form ubah profil. Ditutup dengan membawa profil terbaru bila berhasil.
class EditProfileView extends StatelessWidget {
  const EditProfileView({super.key, required this.initial});

  final UserProfile initial;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          EditProfileViewModel(context.read<ProfileRepository>()),
      child: _EditProfileForm(initial: initial),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm({required this.initial});

  final UserProfile initial;

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial.user.name);
  late final _phone = TextEditingController(text: widget.initial.user.phone);
  late final _fullName = TextEditingController(
    text: widget.initial.profile.fullName,
  );
  late final _address = TextEditingController(
    text: widget.initial.profile.address,
  );
  late final _city = TextEditingController(text: widget.initial.profile.city);
  late final _province = TextEditingController(
    text: widget.initial.profile.province,
  );
  late final _postalCode = TextEditingController(
    text: widget.initial.profile.postalCode,
  );
  late Gender? _gender = widget.initial.profile.gender;
  late DateTime? _birthDate = widget.initial.profile.birthDate;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _fullName,
      _address,
      _city,
      _province,
      _postalCode,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 20),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Pilih tanggal lahir',
    );
    if (picked == null) return;
    setState(() => _birthDate = picked);
    if (mounted) context.read<EditProfileViewModel>().clearError();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final viewModel = context.read<EditProfileViewModel>();
    final success = await viewModel.save(
      name: _name.text,
      phone: _phone.text,
      fullName: _fullName.text,
      gender: _gender,
      birthDate: _birthDate,
      address: _address.text,
      city: _city.text,
      province: _province.text,
      postalCode: _postalCode.text,
    );
    if (success && mounted) Navigator.of(context).pop(viewModel.result);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<EditProfileViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    if (viewModel.errorMessage != null &&
                        !viewModel.hasFieldErrors)
                      Text(
                        viewModel.errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    _textField(
                      viewModel,
                      field: 'name',
                      label: 'Nama akun',
                      controller: _name,
                      capitalization: TextCapitalization.words,
                      validator: (value) => Validators.required(value, 'Nama'),
                    ),
                    _textField(
                      viewModel,
                      field: 'phone',
                      label: 'Nomor telepon',
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                    ),
                    _textField(
                      viewModel,
                      field: 'full_name',
                      label: 'Nama lengkap',
                      controller: _fullName,
                      capitalization: TextCapitalization.words,
                    ),
                    DropdownButtonFormField<Gender>(
                      key: const Key('profile_gender'),
                      initialValue: _gender,
                      forceErrorText: viewModel.fieldError('gender'),
                      decoration: const InputDecoration(
                        labelText: 'Jenis kelamin',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final gender in Gender.values)
                          DropdownMenuItem(
                            value: gender,
                            child: Text(gender.label),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _gender = value);
                        viewModel.clearError();
                      },
                    ),
                    InkWell(
                      key: const Key('profile_birth_date'),
                      onTap: _pickBirthDate,
                      borderRadius: BorderRadius.circular(4),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Tanggal lahir',
                          border: const OutlineInputBorder(),
                          errorText: viewModel.fieldError('birth_date'),
                          suffixIcon: _birthDate == null
                              ? const Icon(Icons.calendar_today_outlined)
                              : IconButton(
                                  tooltip: 'Kosongkan tanggal lahir',
                                  icon: const Icon(Icons.close),
                                  onPressed: () =>
                                      setState(() => _birthDate = null),
                                ),
                        ),
                        isEmpty: _birthDate == null,
                        child: Text(
                          _birthDate == null
                              ? ''
                              : Formatters.date(_birthDate!),
                        ),
                      ),
                    ),
                    _textField(
                      viewModel,
                      field: 'address',
                      label: 'Alamat',
                      controller: _address,
                      capitalization: TextCapitalization.sentences,
                      maxLines: 3,
                    ),
                    _textField(
                      viewModel,
                      field: 'city',
                      label: 'Kota',
                      controller: _city,
                      capitalization: TextCapitalization.words,
                    ),
                    _textField(
                      viewModel,
                      field: 'province',
                      label: 'Provinsi',
                      controller: _province,
                      capitalization: TextCapitalization.words,
                    ),
                    _textField(
                      viewModel,
                      field: 'postal_code',
                      label: 'Kode pos',
                      controller: _postalCode,
                      keyboardType: TextInputType.number,
                    ),
                    SubmitButton(
                      label: 'Simpan',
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
    EditProfileViewModel viewModel, {
    required String field,
    required String label,
    required TextEditingController controller,
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
    int maxLines = 1,
  }) {
    return TextFormField(
      key: Key('profile_$field'),
      controller: controller,
      keyboardType: maxLines > 1 ? TextInputType.multiline : keyboardType,
      textCapitalization: capitalization,
      textInputAction: maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      minLines: 1,
      maxLines: maxLines,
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
