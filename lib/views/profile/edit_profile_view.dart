import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/profile.dart';
import '../../repositories/profile_repository.dart';
import '../../viewmodels/edit_profile_view_model.dart';
import '../widgets/message_banner.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    if (viewModel.errorMessage != null &&
                        !viewModel.hasFieldErrors)
                      MessageBanner(message: viewModel.errorMessage!),
                    _FormSection(
                      title: 'Akun',
                      icon: Icons.verified_user_outlined,
                      children: [
                        _textField(
                          viewModel,
                          field: 'name',
                          label: 'Nama akun',
                          icon: Icons.alternate_email_rounded,
                          controller: _name,
                          capitalization: TextCapitalization.words,
                          validator: (value) =>
                              Validators.required(value, 'Nama'),
                        ),
                        _textField(
                          viewModel,
                          field: 'phone',
                          label: 'Nomor telepon',
                          icon: Icons.phone_outlined,
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                        ),
                      ],
                    ),
                    _FormSection(
                      title: 'Data Diri',
                      icon: Icons.badge_outlined,
                      children: [
                        _textField(
                          viewModel,
                          field: 'full_name',
                          label: 'Nama lengkap',
                          icon: Icons.person_outline_rounded,
                          controller: _fullName,
                          capitalization: TextCapitalization.words,
                        ),
                        DropdownButtonFormField<Gender>(
                          key: const Key('profile_gender'),
                          initialValue: _gender,
                          forceErrorText: viewModel.fieldError('gender'),
                          borderRadius: BorderRadius.circular(16),
                          decoration: const InputDecoration(
                            labelText: 'Jenis kelamin',
                            prefixIcon: Icon(Icons.wc_rounded),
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
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Tanggal lahir',
                              prefixIcon: const Icon(Icons.cake_outlined),
                              errorText: viewModel.fieldError('birth_date'),
                              suffixIcon: _birthDate == null
                                  ? const Icon(Icons.calendar_month_outlined)
                                  : IconButton(
                                      tooltip: 'Kosongkan tanggal lahir',
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () {
                                        setState(() => _birthDate = null);
                                        context
                                            .read<EditProfileViewModel>()
                                            .clearError();
                                      },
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
                      ],
                    ),
                    _FormSection(
                      title: 'Alamat',
                      icon: Icons.location_on_outlined,
                      children: [
                        _textField(
                          viewModel,
                          field: 'address',
                          label: 'Alamat',
                          icon: Icons.home_outlined,
                          controller: _address,
                          capitalization: TextCapitalization.sentences,
                          maxLines: 3,
                        ),
                        _textField(
                          viewModel,
                          field: 'city',
                          label: 'Kota',
                          icon: Icons.location_city_outlined,
                          controller: _city,
                          capitalization: TextCapitalization.words,
                        ),
                        _textField(
                          viewModel,
                          field: 'province',
                          label: 'Provinsi',
                          icon: Icons.map_outlined,
                          controller: _province,
                          capitalization: TextCapitalization.words,
                        ),
                        _textField(
                          viewModel,
                          field: 'postal_code',
                          label: 'Kode pos',
                          icon: Icons.markunread_mailbox_outlined,
                          controller: _postalCode,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    SubmitButton(
                      label: 'Simpan',
                      icon: Icons.check_rounded,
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
    required IconData icon,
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
        prefixIcon: Icon(icon),
        errorMaxLines: 3,
      ),
    );
  }
}

/// Kartu putih berjudul yang mengelompokkan beberapa isian.
class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              Text(title, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}
