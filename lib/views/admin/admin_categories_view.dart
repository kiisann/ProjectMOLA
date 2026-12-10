import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/category.dart';
import '../../repositories/admin_repository.dart';
import '../../viewmodels/admin_categories_view_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/message_banner.dart';
import 'admin_category_form_view.dart';

/// Halaman pengelolaan kategori untuk admin: daftar, tambah, edit, hapus.
class AdminCategoriesView extends StatelessWidget {
  const AdminCategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AdminCategoriesViewModel(context.read<AdminRepository>())..init(),
      child: const _AdminCategoriesBody(),
    );
  }
}

class _AdminCategoriesBody extends StatelessWidget {
  const _AdminCategoriesBody();

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openForm(BuildContext context, {Category? category}) async {
    final viewModel = context.read<AdminCategoriesViewModel>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminCategoryFormView(category: category),
      ),
    );
    if (saved != true || !context.mounted) return;
    await viewModel.refresh();
    if (!context.mounted) return;
    _showMessage(
      context,
      category == null
          ? 'Kategori berhasil ditambahkan.'
          : 'Kategori berhasil diperbarui.',
    );
  }

  Future<void> _confirmDelete(BuildContext context, Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kategori?'),
        content: Text('Kategori "${category.name}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final viewModel = context.read<AdminCategoriesViewModel>();
    final success = await viewModel.deleteCategory(category.id);
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? 'Kategori berhasil dihapus.'
          : viewModel.errorMessage ?? 'Gagal menghapus kategori.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdminCategoriesViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'admin_categories_fab',
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Kategori'),
      ),
      body: _buildBody(context, viewModel),
    );
  }

  Widget _buildBody(BuildContext context, AdminCategoriesViewModel viewModel) {
    if (viewModel.isLoading && viewModel.categories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage case final message?
        when viewModel.categories.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat kategori',
        message: message,
        isError: true,
        action: FilledButton.icon(
          onPressed: viewModel.refresh,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba lagi'),
        ),
      );
    }

    if (viewModel.categories.isEmpty) {
      return const EmptyState(
        icon: Icons.category_outlined,
        title: 'Belum ada kategori',
        message: 'Tekan tombol Tambah Kategori untuk membuat kategori baru.',
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          if (viewModel.isLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (viewModel.errorMessage case final message?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MessageBanner(message: message),
            ),
          for (final category in viewModel.categories) ...[
            _CategoryTile(
              category: category,
              onEdit: () => _openForm(context, category: category),
              onDelete: () => _confirmDelete(context, category),
            ),
            const SizedBox(height: 12),
          ],
          if (viewModel.isLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (viewModel.loadMoreError case final error?)
            Column(
              spacing: 10,
              children: [
                MessageBanner(message: error),
                OutlinedButton(
                  onPressed: viewModel.loadMore,
                  child: const Text('Muat lagi'),
                ),
              ],
            )
          else if (viewModel.hasNextPage)
            Center(
              child: OutlinedButton(
                onPressed: viewModel.loadMore,
                child: const Text('Muat Lebih Banyak'),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  final Category category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.category_outlined,
              color: AppColors.primary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        category.name,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: category.isActive
                            ? AppColors.successSoft
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        category.isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: category.isActive
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (category.slug.isNotEmpty)
                  Text(
                    '/${category.slug}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                if (category.description != null &&
                    category.description!.trim().isNotEmpty)
                  Text(
                    category.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: 'Edit kategori',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Hapus kategori',
                onPressed: onDelete,
                color: AppColors.danger,
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
