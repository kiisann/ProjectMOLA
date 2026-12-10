import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../repositories/admin_repository.dart';
import '../../viewmodels/admin_products_view_model.dart';
import '../widgets/message_banner.dart';
import '../widgets/submit_button.dart';

/// Form tambah dan ubah produk untuk admin. Mengembalikan `true` saat tersimpan.
class AdminProductFormView extends StatelessWidget {
  const AdminProductFormView({
    super.key,
    this.product,
    required this.categories,
  });

  final Product? product;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AdminProductFormViewModel(context.read<AdminRepository>()),
      child: _ProductFormBody(product: product, categories: categories),
    );
  }
}

class _ProductFormBody extends StatefulWidget {
  const _ProductFormBody({this.product, required this.categories});

  final Product? product;
  final List<Category> categories;

  @override
  State<_ProductFormBody> createState() => _ProductFormBodyState();
}

class _ProductFormBodyState extends State<_ProductFormBody> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _slug = TextEditingController(text: widget.product?.slug);
  late final _sku = TextEditingController(text: widget.product?.sku);
  late final _price = TextEditingController(
    text: widget.product == null ? '' : widget.product!.price.round().toString(),
  );
  late final _stock = TextEditingController(
    text: widget.product == null ? '' : widget.product!.stock.toString(),
  );
  late final _weight = TextEditingController(
    text: widget.product == null
        ? '0'
        : widget.product!.weight.round().toString(),
  );
  late final _description = TextEditingController(
    text: widget.product?.description,
  );
  late int? _categoryId =
      widget.product?.category?.id ?? widget.categories.firstOrNull?.id;
  late bool _isActive = widget.product?.isActive ?? true;

  bool get _isEdit => widget.product != null;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _slug,
      _sku,
      _price,
      _stock,
      _weight,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final categoryId = _categoryId;
    if (categoryId == null) return;
    FocusScope.of(context).unfocus();

    final viewModel = context.read<AdminProductFormViewModel>();
    final success = await viewModel.save(
      productId: widget.product?.id,
      categoryId: categoryId,
      name: _name.text,
      slug: _slug.text,
      sku: _sku.text,
      price: double.parse(_price.text.trim()),
      stock: int.parse(_stock.text.trim()),
      weight: double.tryParse(_weight.text.trim()) ?? 0,
      description: _description.text,
      isActive: _isActive,
    );
    if (success && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminProductFormViewModel>();

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk')),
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
                    _FormCard(
                      children: [
                        TextFormField(
                          key: const Key('admin_product_name'),
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              Validators.required(value, 'Nama produk'),
                          forceErrorText: viewModel.fieldError('name'),
                          onChanged: (_) => viewModel.clearError(),
                          decoration: const InputDecoration(
                            labelText: 'Nama produk',
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                          ),
                        ),
                        TextFormField(
                          key: const Key('admin_product_slug'),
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
                          key: const Key('admin_product_sku'),
                          controller: _sku,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          validator: (value) =>
                              Validators.required(value, 'SKU'),
                          forceErrorText: viewModel.fieldError('sku'),
                          onChanged: (_) => viewModel.clearError(),
                          decoration: const InputDecoration(
                            labelText: 'SKU',
                            prefixIcon: Icon(Icons.qr_code_rounded),
                          ),
                        ),
                        DropdownButtonFormField<int>(
                          key: const Key('admin_product_category'),
                          initialValue: _categoryId,
                          forceErrorText: viewModel.fieldError('category_id'),
                          borderRadius: BorderRadius.circular(16),
                          decoration: const InputDecoration(
                            labelText: 'Kategori',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: [
                            for (final category in widget.categories)
                              DropdownMenuItem(
                                value: category.id,
                                child: Text(category.name),
                              ),
                          ],
                          validator: (value) =>
                              value == null ? 'Kategori wajib dipilih.' : null,
                          onChanged: (value) {
                            setState(() => _categoryId = value);
                            viewModel.clearError();
                          },
                        ),
                        Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: TextFormField(
                                key: const Key('admin_product_price'),
                                controller: _price,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
                                validator: (value) {
                                  final parsed = double.tryParse(
                                    value?.trim() ?? '',
                                  );
                                  if (parsed == null || parsed <= 0) {
                                    return 'Harga tidak valid.';
                                  }
                                  return null;
                                },
                                forceErrorText: viewModel.fieldError('price'),
                                onChanged: (_) => viewModel.clearError(),
                                decoration: const InputDecoration(
                                  labelText: 'Harga',
                                  prefixText: 'Rp ',
                                ),
                              ),
                            ),
                            Expanded(
                              child: TextFormField(
                                key: const Key('admin_product_stock'),
                                controller: _stock,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
                                validator: (value) {
                                  final parsed = int.tryParse(
                                    value?.trim() ?? '',
                                  );
                                  if (parsed == null || parsed < 0) {
                                    return 'Stok tidak valid.';
                                  }
                                  return null;
                                },
                                forceErrorText: viewModel.fieldError('stock'),
                                onChanged: (_) => viewModel.clearError(),
                                decoration: const InputDecoration(
                                  labelText: 'Stok',
                                  prefixIcon: Icon(Icons.numbers_rounded),
                                ),
                              ),
                            ),
                          ],
                        ),
                        TextFormField(
                          key: const Key('admin_product_weight'),
                          controller: _weight,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) return null;
                            final parsed = double.tryParse(text);
                            if (parsed == null || parsed < 0) {
                              return 'Berat tidak valid.';
                            }
                            return null;
                          },
                          forceErrorText: viewModel.fieldError('weight'),
                          onChanged: (_) => viewModel.clearError(),
                          decoration: const InputDecoration(
                            labelText: 'Berat (gram)',
                            prefixIcon: Icon(Icons.scale_outlined),
                          ),
                        ),
                        TextFormField(
                          key: const Key('admin_product_description'),
                          controller: _description,
                          minLines: 2,
                          maxLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          forceErrorText: viewModel.fieldError('description'),
                          onChanged: (_) => viewModel.clearError(),
                          decoration: const InputDecoration(
                            labelText: 'Deskripsi (opsional)',
                            prefixIcon: Icon(Icons.description_outlined),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Produk aktif'),
                          subtitle: const Text(
                            'Tampilkan produk ini di katalog pelanggan',
                          ),
                          value: _isActive,
                          onChanged: (value) =>
                              setState(() => _isActive = value),
                        ),
                      ],
                    ),
                    SubmitButton(
                      label: _isEdit ? 'Simpan Perubahan' : 'Tambah Produk',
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

class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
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
          children: children,
        ),
      ),
    );
  }
}
