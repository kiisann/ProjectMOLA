import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../repositories/admin_repository.dart';
import '../../viewmodels/admin_products_view_model.dart';
import '../widgets/message_banner.dart';
import '../widgets/product_image.dart';
import '../widgets/submit_button.dart';

typedef ProductImagePicker = Future<Uint8List?> Function(ImageSource source);

enum _ProductImageAction { camera, gallery, clear }

/// Form tambah dan ubah produk untuk admin. Mengembalikan `true` saat tersimpan.
class AdminProductFormView extends StatelessWidget {
  const AdminProductFormView({
    super.key,
    this.product,
    required this.categories,
    this.pickImage,
  });

  final Product? product;
  final List<Category> categories;
  final ProductImagePicker? pickImage;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AdminProductFormViewModel(context.read<AdminRepository>()),
      child: _ProductFormBody(
        product: product,
        categories: categories,
        pickImage: pickImage,
      ),
    );
  }
}

class _ProductFormBody extends StatefulWidget {
  const _ProductFormBody({
    this.product,
    required this.categories,
    this.pickImage,
  });

  final Product? product;
  final List<Category> categories;
  final ProductImagePicker? pickImage;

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
  List<Category> get _dropdownCategories {
    final productCategory = widget.product?.category;
    if (productCategory == null ||
        widget.categories.any((c) => c.id == productCategory.id)) {
      return widget.categories;
    }
    return [productCategory, ...widget.categories];
  }

  late int? _categoryId = () {
    final categories = _dropdownCategories;
    final currentId = widget.product?.category?.id;
    if (currentId != null && categories.any((c) => c.id == currentId)) {
      return currentId;
    }
    return categories.firstOrNull?.id;
  }();
  late bool _isActive = widget.product?.isActive ?? true;
  Uint8List? _imageBytes;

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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _selectImageSource() async {
    final action = await showModalBottomSheet<_ProductImageAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, _ProductImageAction.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, _ProductImageAction.gallery),
            ),
            if (_imageBytes != null)
              ListTile(
                leading: const Icon(
                  Icons.undo_rounded,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Batalkan foto baru',
                  style: TextStyle(color: AppColors.danger),
                ),
                onTap: () => Navigator.pop(context, _ProductImageAction.clear),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _ProductImageAction.camera:
        await _pickImage(ImageSource.camera);
      case _ProductImageAction.gallery:
        await _pickImage(ImageSource.gallery);
      case _ProductImageAction.clear:
        setState(() => _imageBytes = null);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final viewModel = context.read<AdminProductFormViewModel>();
    final Uint8List? bytes;
    if (widget.pickImage != null) {
      bytes = await widget.pickImage!(source);
    } else {
      final XFile? file;
      try {
        file = await ImagePicker().pickImage(
          source: source,
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 85,
        );
      } on PlatformException {
        if (mounted) {
          _showMessage('Tidak bisa membuka kamera atau galeri.');
        }
        return;
      }
      bytes = file == null ? null : await file.readAsBytes();
    }
    if (bytes == null || !mounted) return;

    final error = viewModel.validateImage(bytes);
    if (error != null) {
      _showMessage(error);
      return;
    }

    viewModel.clearError();
    setState(() => _imageBytes = bytes);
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
      imageBytes: _imageBytes,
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
                    _ProductImageCard(
                      imageBytes: _imageBytes,
                      existingImageUrl: widget.product?.imageUrl,
                      errorText: viewModel.fieldError('image'),
                      onPick: viewModel.isLoading ? null : _selectImageSource,
                      onClearNew: _imageBytes == null || viewModel.isLoading
                          ? null
                          : () => setState(() => _imageBytes = null),
                    ),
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
                            for (final category in _dropdownCategories)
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

class _ProductImageCard extends StatelessWidget {
  const _ProductImageCard({
    required this.imageBytes,
    required this.existingImageUrl,
    required this.errorText,
    required this.onPick,
    required this.onClearNew,
  });

  final Uint8List? imageBytes;
  final String? existingImageUrl;
  final String? errorText;
  final VoidCallback? onPick;
  final VoidCallback? onClearNew;

  bool get _hasPhoto => imageBytes != null || existingImageUrl != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _FormCard(
      children: [
        Row(
          spacing: 8,
          children: [
            const Icon(Icons.image_outlined, size: 20, color: AppColors.primary),
            Expanded(
              child: Text('Foto Produk', style: theme.textTheme.titleSmall),
            ),
            if (imageBytes != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Foto baru',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        Container(
          height: 180,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: errorText != null ? AppColors.danger : AppColors.border,
            ),
          ),
          child: imageBytes != null
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: Image.memory(
                    imageBytes!,
                    key: const Key('admin_product_image_preview'),
                    fit: BoxFit.contain,
                  ),
                )
              : existingImageUrl != null
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: ProductImage(
                    imageUrl: existingImageUrl,
                    iconSize: 48,
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    const Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 40,
                      color: AppColors.textHint,
                    ),
                    Text(
                      'Belum ada foto produk',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'JPG, PNG, atau WEBP (maks. 2 MB)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
        ),
        if (errorText != null)
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.danger),
          ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('admin_product_pick_image'),
                onPressed: onPick,
                icon: Icon(
                  _hasPhoto
                      ? Icons.photo_camera_outlined
                      : Icons.upload_rounded,
                  size: 18,
                ),
                label: Text(_hasPhoto ? 'Ganti Foto' : 'Upload Foto'),
              ),
            ),
            if (onClearNew != null)
              TextButton(
                onPressed: onClearNew,
                child: const Text('Batal ganti'),
              ),
          ],
        ),
      ],
    );
  }
}
