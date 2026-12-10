import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../models/category.dart';
import '../../repositories/admin_repository.dart';
import '../../viewmodels/admin_categories_view_model.dart';
import '../widgets/message_banner.dart';
import '../widgets/submit_button.dart';

/// Form tambah dan ubah kategori untuk admin. Mengembalikan `true` saat
/// tersimpan.
class AdminCategoryFormView extends StatelessWidget {
  const AdminCategoryFormView({super.key, this.category});

  final Category? category;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AdminCategoryFormViewModel(context.read<AdminRepository>()),
      child: _CategoryFormBody(category: category),
    );
  }
}

class _CategoryFormBody extends StatefulWidget {
  const _CategoryFormBody({this.category});

  final Category? category;

  @override
  State<_CategoryFormBody> createState() => _CategoryFormBodyState();
}

class _CategoryFormBodyState extends State<_CategoryFormBody> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  late final _slug = TextEditingController(text: widget.category?.slug);
  late final _description = TextEditingController(
    text: widget.category?.description,
  );
  late bool _isActive = widget.category?.isActive ?? true;

  bool get _isEdit => widget.category != null;

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final viewModel = context.read<AdminCategoryFormViewModel>();
    final success = await viewModel.save(
      categoryId: widget.category?.id,
      name: _name.text,
      slug: _slug.text,
      description: _description.text,
      isActive: _isActive,
    );
    if (success && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminCategoryFormViewModel>();

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Kategori' : 'Tambah Kategori')),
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
                    Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 14,
                          children: [
                            TextFormField(
                              key: const Key('admin_category_name'),
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (value) =>
                                  Validators.required(value, 'Nama kategori'),
                              forceErrorText: viewModel.fieldError('name'),
                              onChanged: (_) => viewModel.clearError(),
                              decoration: const InputDecoration(
                                labelText: 'Nama kategori',
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                            ),
                            TextFormField(
                              key: const Key('admin_category_slug'),
                              controller: _slug,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              forceErrorText: viewModel.fieldError('slug'),
                              onChanged: (_) => viewModel.clearError(),
                              decoration: const InputDecoration(
                                labelText: 'Slug (opsional)',
                                prefixIcon: Icon(Icons.link_rounded),
                              ),
                            ),
                            TextFormField(
                              key: const Key('admin_category_description'),
                              controller: _description,
                              minLines: 2,
                              maxLines: 4,
                              textCapitalization: TextCapitalization.sentences,
                              forceErrorText: viewModel.fieldError(
                                'description',
                              ),
                              onChanged: (_) => viewModel.clearError(),
                              decoration: const InputDecoration(
                                labelText: 'Deskripsi (opsional)',
                                prefixIcon: Icon(Icons.description_outlined),
                              ),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Kategori aktif'),
                              subtitle: const Text(
                                'Tampilkan kategori ini di katalog pelanggan',
                              ),
                              value: _isActive,
                              onChanged: (value) =>
                                  setState(() => _isActive = value),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SubmitButton(
                      label: _isEdit ? 'Simpan Perubahan' : 'Tambah Kategori',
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
}
